import 'package:dash_superadmin/data/repositories/organization_repository.dart';
import 'package:dash_superadmin/domain/entities/admin_form.dart';
import 'package:dash_superadmin/domain/entities/organization_form.dart';

class RegisterOrganizationResult {
  const RegisterOrganizationResult({
    required this.organizationId,
    required this.adminUserId,
  });

  final String organizationId;
  final String adminUserId;
}

class RegisterOrganizationWithAdminUseCase {
  RegisterOrganizationWithAdminUseCase({
    required OrganizationRepository repository,
  }) : _repository = repository;

  final OrganizationRepository _repository;

  Future<RegisterOrganizationResult> call({
    required OrganizationForm organization,
    required AdminForm admin,
    required String creatorUserId,
  }) async {
    final organizationId = await _repository.createOrganization(
      form: organization,
      creatorUserId: creatorUserId,
    );

    final adminUserId =
        await _repository.createOrUpdateAdmin(admin.normalized());

    await _repository.linkUserWithOrganization(
      userId: adminUserId,
      organizationId: organizationId,
      organizationName: organization.name,
      userName: admin.name,
      role: 'ADMIN',
    );

    return RegisterOrganizationResult(
      organizationId: organizationId,
      adminUserId: adminUserId,
    );
  }
}

