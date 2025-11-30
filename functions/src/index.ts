import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions';

admin.initializeApp();

const db = admin.firestore();
const ANALYTICS_COLLECTION = 'ANALYTICS';
const CLIENTS_COLLECTION = 'CLIENTS';
const SOURCE_KEY = 'clients';

interface FinancialContext {
  fyLabel: string;
  fyStart: Date;
  fyEnd: Date;
  monthKey: string;
}

function getFinancialContext(date: Date): FinancialContext {
  const month = date.getUTCMonth(); // 0-based
  const year = date.getUTCFullYear();
  const fyStartYear = month >= 3 ? year : year - 1; // FY starts in April
  const fyLabel = `FY${String(fyStartYear % 100).padStart(2, '0')}${String(
    (fyStartYear + 1) % 100,
  ).padStart(2, '0')}`;
  const monthKey = `${date.getUTCFullYear()}-${String(month + 1).padStart(
    2,
    '0',
  )}`;

  const fyStart = new Date(Date.UTC(fyStartYear, 3, 1, 0, 0, 0));
  const fyEnd = new Date(Date.UTC(fyStartYear + 1, 3, 1, 0, 0, 0));

  return { fyLabel, fyStart, fyEnd, monthKey };
}

async function seedAnalyticsDoc(
  docRef: FirebaseFirestore.DocumentReference,
  fyLabel: string,
) {
  await docRef.set(
    {
      source: SOURCE_KEY,
      financialYear: fyLabel,
      generatedAt: admin.firestore.FieldValue.serverTimestamp(),
      'metadata.sourceCollections':
          admin.firestore.FieldValue.arrayUnion('CLIENTS'),
      'metrics.activeClients.type': 'monthly',
      'metrics.activeClients.unit': 'count',
      'metrics.userOnboarding.type': 'monthly',
      'metrics.userOnboarding.unit': 'count',
    },
    { merge: true },
  );
}

function getCreationDate(
  snapshot: FirebaseFirestore.DocumentSnapshot,
): Date {
  const createdAt = snapshot.get('createdAt') as
    | admin.firestore.Timestamp
    | undefined;
  if (createdAt) {
    return createdAt.toDate();
  }
  return snapshot.createTime?.toDate() ?? new Date();
}

export const onClientCreated = functions.firestore
  .document(`${CLIENTS_COLLECTION}/{clientId}`)
  .onCreate(async (snapshot) => {
    const createdAt = getCreationDate(snapshot);
    const { fyLabel, monthKey } = getFinancialContext(createdAt);
    const analyticsRef = db
      .collection(ANALYTICS_COLLECTION)
      .doc(`${SOURCE_KEY}_${fyLabel}`);

    await seedAnalyticsDoc(analyticsRef, fyLabel);

    await analyticsRef.set(
      {
        generatedAt: admin.firestore.FieldValue.serverTimestamp(),
        [`metrics.activeClients.values.${monthKey}`]:
          admin.firestore.FieldValue.increment(1),
        [`metrics.userOnboarding.values.${monthKey}`]:
          admin.firestore.FieldValue.increment(1),
      },
      { merge: true },
    );
  });

export const rebuildClientAnalytics = functions.pubsub
  .schedule('every 24 hours')
  .timeZone('UTC')
  .onRun(async () => {
    const now = new Date();
    const { fyLabel, fyStart, fyEnd } = getFinancialContext(now);
    const analyticsRef = db
      .collection(ANALYTICS_COLLECTION)
      .doc(`${SOURCE_KEY}_${fyLabel}`);

    const clientsSnapshot = await db.collection(CLIENTS_COLLECTION).get();

    const onboardingCounts: Record<string, number> = {};
    const creationDates: Date[] = [];

    clientsSnapshot.forEach((doc) => {
      const createdAt = getCreationDate(doc);
      if (createdAt < fyEnd) {
        creationDates.push(createdAt);
      }

      if (createdAt >= fyStart && createdAt < fyEnd) {
        const { monthKey } = getFinancialContext(createdAt);
        onboardingCounts[monthKey] = (onboardingCounts[monthKey] ?? 0) + 1;
      }
    });

    creationDates.sort((a, b) => a.getTime() - b.getTime());

    const activeCounts: Record<string, number> = {};
    let pointer = 0;

    for (let i = 0; i < 12; i += 1) {
      const iterMonth = new Date(
        Date.UTC(fyStart.getUTCFullYear(), fyStart.getUTCMonth() + i, 1),
      );
      const monthKey = `${iterMonth.getUTCFullYear()}-${String(
        iterMonth.getUTCMonth() + 1,
      ).padStart(2, '0')}`;
      const monthEnd = new Date(iterMonth);
      monthEnd.setUTCMonth(monthEnd.getUTCMonth() + 1, 0);
      monthEnd.setUTCHours(23, 59, 59, 999);

      while (
        pointer < creationDates.length &&
        creationDates[pointer].getTime() <= monthEnd.getTime()
      ) {
        pointer += 1;
      }

      activeCounts[monthKey] = pointer;
    }

    await seedAnalyticsDoc(analyticsRef, fyLabel);
    await analyticsRef.set(
      {
        generatedAt: admin.firestore.FieldValue.serverTimestamp(),
        'metrics.activeClients.values': activeCounts,
        'metrics.userOnboarding.values': onboardingCounts,
      },
      { merge: true },
    );
  });

interface WhatsappSettings {
  enabled: boolean;
  token: string;
  phoneId: string;
  welcomeTemplateId?: string;
  languageCode?: string;
}

async function loadWhatsappSettings(
  organizationId: string | undefined,
): Promise<WhatsappSettings | null> {
  // First, try to load organization-specific settings
  if (organizationId) {
    // Trim whitespace from organizationId to handle document IDs with leading/trailing spaces
    const trimmedOrgId = organizationId.trim();
    const collectionName = 'WHATSAPP_SETTINGS';
    const orgSettingsRef = db.collection(collectionName).doc(trimmedOrgId);
    const docPath = `${collectionName}/${trimmedOrgId}`;

    console.log(
      '[WhatsApp] Attempting to load org settings',
      {
        organizationId,
        trimmedOrgId,
        docPath,
        collectionName,
      },
    );

    const orgSettingsDoc = await orgSettingsRef.get();

    console.log(
      '[WhatsApp] Document read result',
      {
        organizationId,
        trimmedOrgId,
        docPath,
        exists: orgSettingsDoc.exists,
        hasData: !!orgSettingsDoc.data(),
      },
    );

    if (orgSettingsDoc.exists) {
      const data = orgSettingsDoc.data();
      console.log(
        '[WhatsApp] Found org settings document',
        {
          organizationId,
          trimmedOrgId,
          docPath,
          enabled: data?.enabled,
          enabledType: typeof data?.enabled,
          hasToken: !!data?.token,
          hasPhoneId: !!data?.phoneId,
          dataKeys: data ? Object.keys(data) : [],
        },
      );

      if (data && data.enabled === true) {
        if (!data.token || !data.phoneId) {
          console.log(
            '[WhatsApp] Org settings missing token or phoneId',
            {
              organizationId,
              trimmedOrgId,
              hasToken: !!data.token,
              hasPhoneId: !!data.phoneId,
            },
          );
          return null;
        }
        return {
          enabled: true,
          token: data.token as string,
          phoneId: data.phoneId as string,
          welcomeTemplateId: data.welcomeTemplateId as string | undefined,
          languageCode: data.languageCode as string | undefined,
        };
      } else {
        // Org has settings but WhatsApp is disabled for them
        console.log(
          '[WhatsApp] Org settings exist but enabled is false or missing',
          {
            organizationId,
            trimmedOrgId,
            enabled: data?.enabled,
            enabledType: typeof data?.enabled,
          },
        );
        return null;
      }
    } else {
      // Try to list documents in the collection to debug
      try {
        const snapshot = await db.collection(collectionName).limit(5).get();
        const existingDocIds = snapshot.docs.map((doc) => doc.id);
        console.log(
          '[WhatsApp] No org settings document found',
          {
            organizationId,
            trimmedOrgId,
            collection: collectionName,
            docPath,
            lookingFor: trimmedOrgId,
            existingDocIds,
            docCount: snapshot.size,
          },
        );
      } catch (error) {
        console.error(
          '[WhatsApp] Error checking collection',
          { organizationId, trimmedOrgId, collection: collectionName, error },
        );
      }
    }
  }

  // Fallback to global config (for backward compatibility)
  const globalConfig: any = (functions.config() as any).whatsapp ?? {};
  if (
    globalConfig.token &&
    globalConfig.phone_id &&
    globalConfig.enabled !== 'false'
  ) {
    console.log('[WhatsApp] Using global config fallback');
    return {
      enabled: true,
      token: globalConfig.token,
      phoneId: globalConfig.phone_id,
      welcomeTemplateId: globalConfig.welcome_template_id,
      languageCode: globalConfig.language_code,
    };
  }

  console.log('[WhatsApp] No settings found (neither org-specific nor global)');
  return null;
}

async function sendWhatsappWelcomeMessage(
  to: string,
  clientName: string | undefined,
  organizationId: string | undefined,
  clientId: string,
) {
  const settings = await loadWhatsappSettings(organizationId);
  if (!settings) {
    console.log(
      '[WhatsApp] Skipping send – no settings or disabled.',
      { clientId, organizationId },
    );
    return;
  }

  const url = `https://graph.facebook.com/v19.0/${settings.phoneId}/messages`;
  const displayName = clientName && clientName.trim().length > 0
    ? clientName.trim()
    : 'there';

  // Mask token for logging (show first 10 chars only)
  const maskedToken = settings.token
    ? `${settings.token.substring(0, 10)}...${settings.token.substring(settings.token.length - 4)}`
    : 'missing';

  console.log('[WhatsApp] Sending welcome message', {
    organizationId,
    clientId,
    to: to.substring(0, 4) + '****', // Mask phone number
    phoneId: settings.phoneId,
    templateId: settings.welcomeTemplateId ?? 'client_welcome',
    tokenPreview: maskedToken,
  });

  const payload = {
    messaging_product: 'whatsapp',
    to: to,
    type: 'template',
    template: {
      name: settings.welcomeTemplateId ?? 'client_welcome',
      language: {
        code: settings.languageCode ?? 'en',
      },
      components: [
        {
          type: 'body',
          parameters: [
            {
              type: 'text',
              text: displayName,
            },
          ],
        },
      ],
    },
  };

  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${settings.token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(payload),
  });

  if (!response.ok) {
    const text = await response.text();
    let errorDetails: any;
    try {
      errorDetails = JSON.parse(text);
    } catch {
      errorDetails = text;
    }

    console.error(
      '[WhatsApp] Failed to send welcome message',
      {
        status: response.status,
        statusText: response.statusText,
        error: errorDetails,
        organizationId,
        clientId,
        phoneId: settings.phoneId,
        url,
      },
    );

    // Provide helpful error messages for common issues
    if (response.status === 400 && errorDetails?.error) {
      const errorCode = errorDetails.error.code;
      const errorSubcode = errorDetails.error.error_subcode;
      if (errorCode === 100 && errorSubcode === 33) {
        console.error(
          '[WhatsApp] Phone Number ID issue:',
          'The Phone Number ID does not exist, lacks permissions, or belongs to a different WhatsApp Business Account.',
          'Verify in Meta Business Suite that:',
          '1. Phone Number ID matches the one in your settings',
          '2. Access token has permission for this Phone Number ID',
          '3. Both token and Phone Number ID belong to the same WhatsApp Business Account',
        );
      }
    }
  } else {
    const result = await response.json().catch(() => ({}));
    console.log('[WhatsApp] Welcome message sent successfully', {
      clientId,
      to: to.substring(0, 4) + '****',
      organizationId,
      messageId: result.messages?.[0]?.id,
    });
  }
}

export const onClientCreatedSendWhatsappWelcome = functions.firestore
  .document(`${CLIENTS_COLLECTION}/{clientId}`)
  .onCreate(async (snapshot, context) => {
    const data = snapshot.data() as {
      name?: string;
      primaryPhone?: string;
      primaryPhoneNormalized?: string;
      organizationId?: string;
    } | undefined;

    if (!data) return;

    const phone = (data.primaryPhoneNormalized || data.primaryPhone || '').trim();
    if (!phone) {
      console.log(
        '[WhatsApp] No phone found on client, skipping welcome.',
        context.params.clientId,
      );
      return;
    }

    // Try to get organizationId from client document, or use default
    let organizationId = data.organizationId;
    if (!organizationId) {
      // Fallback: try to infer from global config or use a default org
      const globalConfig: any = (functions.config() as any).whatsapp ?? {};
      if (globalConfig.default_org_id) {
        organizationId = globalConfig.default_org_id;
        console.log(
          '[WhatsApp] Using default org from config',
          organizationId,
        );
      } else {
        console.log(
          '[WhatsApp] No organizationId on client and no default configured, skipping.',
          context.params.clientId,
        );
        return;
      }
    }

    await sendWhatsappWelcomeMessage(
      phone,
      data.name,
      organizationId,
      context.params.clientId,
    );
  });

