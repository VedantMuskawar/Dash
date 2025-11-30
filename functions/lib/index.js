"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.onClientCreatedSendWhatsappWelcome = exports.rebuildClientAnalytics = exports.onClientCreated = void 0;
const admin = __importStar(require("firebase-admin"));
const functions = __importStar(require("firebase-functions"));
admin.initializeApp();
const db = admin.firestore();
const ANALYTICS_COLLECTION = 'ANALYTICS';
const CLIENTS_COLLECTION = 'CLIENTS';
const SOURCE_KEY = 'clients';
function getFinancialContext(date) {
    const month = date.getUTCMonth(); // 0-based
    const year = date.getUTCFullYear();
    const fyStartYear = month >= 3 ? year : year - 1; // FY starts in April
    const fyLabel = `FY${String(fyStartYear % 100).padStart(2, '0')}${String((fyStartYear + 1) % 100).padStart(2, '0')}`;
    const monthKey = `${date.getUTCFullYear()}-${String(month + 1).padStart(2, '0')}`;
    const fyStart = new Date(Date.UTC(fyStartYear, 3, 1, 0, 0, 0));
    const fyEnd = new Date(Date.UTC(fyStartYear + 1, 3, 1, 0, 0, 0));
    return { fyLabel, fyStart, fyEnd, monthKey };
}
async function seedAnalyticsDoc(docRef, fyLabel) {
    await docRef.set({
        source: SOURCE_KEY,
        financialYear: fyLabel,
        generatedAt: admin.firestore.FieldValue.serverTimestamp(),
        'metadata.sourceCollections': admin.firestore.FieldValue.arrayUnion('CLIENTS'),
        'metrics.activeClients.type': 'monthly',
        'metrics.activeClients.unit': 'count',
        'metrics.userOnboarding.type': 'monthly',
        'metrics.userOnboarding.unit': 'count',
    }, { merge: true });
}
function getCreationDate(snapshot) {
    var _a, _b;
    const createdAt = snapshot.get('createdAt');
    if (createdAt) {
        return createdAt.toDate();
    }
    return (_b = (_a = snapshot.createTime) === null || _a === void 0 ? void 0 : _a.toDate()) !== null && _b !== void 0 ? _b : new Date();
}
exports.onClientCreated = functions.firestore
    .document(`${CLIENTS_COLLECTION}/{clientId}`)
    .onCreate(async (snapshot) => {
    const createdAt = getCreationDate(snapshot);
    const { fyLabel, monthKey } = getFinancialContext(createdAt);
    const analyticsRef = db
        .collection(ANALYTICS_COLLECTION)
        .doc(`${SOURCE_KEY}_${fyLabel}`);
    await seedAnalyticsDoc(analyticsRef, fyLabel);
    await analyticsRef.set({
        generatedAt: admin.firestore.FieldValue.serverTimestamp(),
        [`metrics.activeClients.values.${monthKey}`]: admin.firestore.FieldValue.increment(1),
        [`metrics.userOnboarding.values.${monthKey}`]: admin.firestore.FieldValue.increment(1),
    }, { merge: true });
});
exports.rebuildClientAnalytics = functions.pubsub
    .schedule('every 24 hours')
    .timeZone('UTC')
    .onRun(async () => {
    const now = new Date();
    const { fyLabel, fyStart, fyEnd } = getFinancialContext(now);
    const analyticsRef = db
        .collection(ANALYTICS_COLLECTION)
        .doc(`${SOURCE_KEY}_${fyLabel}`);
    const clientsSnapshot = await db.collection(CLIENTS_COLLECTION).get();
    const onboardingCounts = {};
    const creationDates = [];
    clientsSnapshot.forEach((doc) => {
        var _a;
        const createdAt = getCreationDate(doc);
        if (createdAt < fyEnd) {
            creationDates.push(createdAt);
        }
        if (createdAt >= fyStart && createdAt < fyEnd) {
            const { monthKey } = getFinancialContext(createdAt);
            onboardingCounts[monthKey] = ((_a = onboardingCounts[monthKey]) !== null && _a !== void 0 ? _a : 0) + 1;
        }
    });
    creationDates.sort((a, b) => a.getTime() - b.getTime());
    const activeCounts = {};
    let pointer = 0;
    for (let i = 0; i < 12; i += 1) {
        const iterMonth = new Date(Date.UTC(fyStart.getUTCFullYear(), fyStart.getUTCMonth() + i, 1));
        const monthKey = `${iterMonth.getUTCFullYear()}-${String(iterMonth.getUTCMonth() + 1).padStart(2, '0')}`;
        const monthEnd = new Date(iterMonth);
        monthEnd.setUTCMonth(monthEnd.getUTCMonth() + 1, 0);
        monthEnd.setUTCHours(23, 59, 59, 999);
        while (pointer < creationDates.length &&
            creationDates[pointer].getTime() <= monthEnd.getTime()) {
            pointer += 1;
        }
        activeCounts[monthKey] = pointer;
    }
    await seedAnalyticsDoc(analyticsRef, fyLabel);
    await analyticsRef.set({
        generatedAt: admin.firestore.FieldValue.serverTimestamp(),
        'metrics.activeClients.values': activeCounts,
        'metrics.userOnboarding.values': onboardingCounts,
    }, { merge: true });
});
async function loadWhatsappSettings(organizationId) {
    var _a;
    // First, try to load organization-specific settings
    if (organizationId) {
        const collectionName = 'WHATSAPP_SETTINGS';
        const orgSettingsRef = db.collection(collectionName).doc(organizationId);
        const docPath = `${collectionName}/${organizationId}`;
        console.log('[WhatsApp] Attempting to load org settings', {
            organizationId,
            docPath,
            collectionName,
        });
        const orgSettingsDoc = await orgSettingsRef.get();
        console.log('[WhatsApp] Document read result', {
            organizationId,
            docPath,
            exists: orgSettingsDoc.exists,
            hasData: !!orgSettingsDoc.data(),
        });
        if (orgSettingsDoc.exists) {
            const data = orgSettingsDoc.data();
            console.log('[WhatsApp] Found org settings document', {
                organizationId,
                docPath,
                enabled: data === null || data === void 0 ? void 0 : data.enabled,
                enabledType: typeof (data === null || data === void 0 ? void 0 : data.enabled),
                hasToken: !!(data === null || data === void 0 ? void 0 : data.token),
                hasPhoneId: !!(data === null || data === void 0 ? void 0 : data.phoneId),
                dataKeys: data ? Object.keys(data) : [],
            });
            if (data && data.enabled === true) {
                if (!data.token || !data.phoneId) {
                    console.log('[WhatsApp] Org settings missing token or phoneId', {
                        organizationId,
                        hasToken: !!data.token,
                        hasPhoneId: !!data.phoneId,
                    });
                    return null;
                }
                return {
                    enabled: true,
                    token: data.token,
                    phoneId: data.phoneId,
                    welcomeTemplateId: data.welcomeTemplateId,
                    languageCode: data.languageCode,
                };
            }
            else {
                // Org has settings but WhatsApp is disabled for them
                console.log('[WhatsApp] Org settings exist but enabled is false or missing', {
                    organizationId,
                    enabled: data === null || data === void 0 ? void 0 : data.enabled,
                    enabledType: typeof (data === null || data === void 0 ? void 0 : data.enabled),
                });
                return null;
            }
        }
        else {
            // Try to list documents in the collection to debug
            try {
                const snapshot = await db.collection(collectionName).limit(5).get();
                const existingDocIds = snapshot.docs.map((doc) => doc.id);
                console.log('[WhatsApp] No org settings document found', {
                    organizationId,
                    collection: collectionName,
                    docPath,
                    lookingFor: organizationId,
                    existingDocIds,
                    docCount: snapshot.size,
                });
            }
            catch (error) {
                console.error('[WhatsApp] Error checking collection', { organizationId, collection: collectionName, error });
            }
        }
    }
    // Fallback to global config (for backward compatibility)
    const globalConfig = (_a = functions.config().whatsapp) !== null && _a !== void 0 ? _a : {};
    if (globalConfig.token &&
        globalConfig.phone_id &&
        globalConfig.enabled !== 'false') {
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
async function sendWhatsappWelcomeMessage(to, clientName, organizationId, clientId) {
    var _a, _b;
    const settings = await loadWhatsappSettings(organizationId);
    if (!settings) {
        console.log('[WhatsApp] Skipping send – no settings or disabled.', { clientId, organizationId });
        return;
    }
    const url = `https://graph.facebook.com/v19.0/${settings.phoneId}/messages`;
    const displayName = clientName && clientName.trim().length > 0
        ? clientName.trim()
        : 'there';
    const payload = {
        messaging_product: 'whatsapp',
        to: to,
        type: 'template',
        template: {
            name: (_a = settings.welcomeTemplateId) !== null && _a !== void 0 ? _a : 'client_welcome',
            language: {
                code: (_b = settings.languageCode) !== null && _b !== void 0 ? _b : 'en',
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
        console.error('[WhatsApp] Failed to send welcome message', response.status, text, { organizationId, clientId });
    }
    else {
        console.log('[WhatsApp] Welcome message sent', {
            clientId,
            to,
            organizationId,
        });
    }
}
exports.onClientCreatedSendWhatsappWelcome = functions.firestore
    .document(`${CLIENTS_COLLECTION}/{clientId}`)
    .onCreate(async (snapshot, context) => {
    var _a;
    const data = snapshot.data();
    if (!data)
        return;
    const phone = (data.primaryPhoneNormalized || data.primaryPhone || '').trim();
    if (!phone) {
        console.log('[WhatsApp] No phone found on client, skipping welcome.', context.params.clientId);
        return;
    }
    // Try to get organizationId from client document, or use default
    let organizationId = data.organizationId;
    if (!organizationId) {
        // Fallback: try to infer from global config or use a default org
        const globalConfig = (_a = functions.config().whatsapp) !== null && _a !== void 0 ? _a : {};
        if (globalConfig.default_org_id) {
            organizationId = globalConfig.default_org_id;
            console.log('[WhatsApp] Using default org from config', organizationId);
        }
        else {
            console.log('[WhatsApp] No organizationId on client and no default configured, skipping.', context.params.clientId);
            return;
        }
    }
    await sendWhatsappWelcomeMessage(phone, data.name, organizationId, context.params.clientId);
});
//# sourceMappingURL=index.js.map