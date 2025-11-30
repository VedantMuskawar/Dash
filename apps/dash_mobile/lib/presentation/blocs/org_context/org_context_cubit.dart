import 'package:dash_mobile/domain/entities/organization_membership.dart';
import 'package:dash_mobile/domain/entities/organization_role.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrganizationContextState {
  const OrganizationContextState({
    this.organization,
    this.financialYear,
    this.role,
  });

  final OrganizationMembership? organization;
  final String? financialYear;
  final OrganizationRole? role;

  bool get hasSelection =>
      organization != null && (financialYear?.isNotEmpty ?? false);

  OrganizationContextState copyWith({
    OrganizationMembership? organization,
    String? financialYear,
    OrganizationRole? role,
  }) {
    return OrganizationContextState(
      organization: organization ?? this.organization,
      financialYear: financialYear ?? this.financialYear,
      role: role ?? this.role,
    );
  }
}

class OrganizationContextCubit extends Cubit<OrganizationContextState> {
  OrganizationContextCubit() : super(const OrganizationContextState());

  void setContext({
    required OrganizationMembership organization,
    required String financialYear,
    required OrganizationRole role,
  }) {
    emit(
      OrganizationContextState(
        organization: organization,
        financialYear: financialYear,
        role: role,
      ),
    );
  }

  void clear() => emit(const OrganizationContextState());
}

