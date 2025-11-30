import 'package:dash_mobile/config/app_router.dart';
import 'package:dash_mobile/config/app_theme.dart';
import 'package:dash_mobile/data/datasources/firestore_user_checker.dart';
import 'package:dash_mobile/data/repositories/auth_repository.dart';
import 'package:dash_mobile/data/datasources/employees_data_source.dart';
import 'package:dash_mobile/data/datasources/products_data_source.dart';
import 'package:dash_mobile/data/datasources/roles_data_source.dart';
import 'package:dash_mobile/data/datasources/user_organization_data_source.dart';
import 'package:dash_mobile/data/datasources/delivery_zones_data_source.dart';
import 'package:dash_mobile/data/repositories/delivery_zones_repository.dart';
import 'package:dash_mobile/data/datasources/users_data_source.dart';
import 'package:dash_mobile/data/datasources/payment_accounts_data_source.dart';
import 'package:dash_mobile/data/datasources/vehicles_data_source.dart';
import 'package:dash_mobile/data/datasources/pending_orders_data_source.dart';
import 'package:dash_mobile/data/repositories/pending_orders_repository.dart';
import 'package:dash_mobile/data/repositories/analytics_repository.dart';
import 'package:dash_mobile/data/repositories/clients_repository.dart';
import 'package:dash_mobile/data/repositories/employees_repository.dart';
import 'package:dash_mobile/data/repositories/products_repository.dart';
import 'package:dash_mobile/data/repositories/roles_repository.dart';
import 'package:dash_mobile/data/repositories/user_organization_repository.dart';
import 'package:dash_mobile/data/repositories/users_repository.dart';
import 'package:dash_mobile/data/repositories/payment_accounts_repository.dart';
import 'package:dash_mobile/data/repositories/vehicles_repository.dart';
import 'package:dash_mobile/data/services/client_service.dart';
import 'package:dash_mobile/data/services/analytics_service.dart';
import 'package:dash_mobile/data/services/qr_code_service.dart';
import 'package:dash_mobile/presentation/blocs/auth/auth_bloc.dart';
import 'package:dash_mobile/presentation/blocs/org_context/org_context_cubit.dart';
import 'package:dash_mobile/presentation/blocs/org_selector/org_selector_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DashMobileApp extends StatelessWidget {
  const DashMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authRepository = AuthRepository();
    final userChecker = FirestoreUserChecker(firestore: authRepository.firestore);

    final organizationRepository = UserOrganizationRepository(
      dataSource: UserOrganizationDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final rolesRepository = RolesRepository(
      dataSource: RolesDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final productsRepository = ProductsRepository(
      dataSource: ProductsDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final employeesRepository = EmployeesRepository(
      dataSource: EmployeesDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final usersRepository = UsersRepository(
      dataSource: UsersDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final deliveryZonesRepository = DeliveryZonesRepository(
      dataSource: DeliveryZonesDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final paymentAccountsRepository = PaymentAccountsRepository(
      dataSource: PaymentAccountsDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final vehiclesRepository = VehiclesRepository(
      dataSource: VehiclesDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final pendingOrdersRepository = PendingOrdersRepository(
      dataSource: PendingOrdersDataSource(
        firestore: authRepository.firestore,
      ),
    );

    final clientsRepository = ClientsRepository(
      service: ClientService(
        firestore: authRepository.firestore,
      ),
    );

    final analyticsRepository = AnalyticsRepository(
      service: AnalyticsService(
        firestore: authRepository.firestore,
      ),
    );

    final qrCodeService = QrCodeService();

    final router = buildRouter();
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: userChecker),
        RepositoryProvider.value(value: organizationRepository),
        RepositoryProvider.value(value: rolesRepository),
        RepositoryProvider.value(value: productsRepository),
        RepositoryProvider.value(value: employeesRepository),
        RepositoryProvider.value(value: usersRepository),
        RepositoryProvider.value(value: deliveryZonesRepository),
        RepositoryProvider.value(value: paymentAccountsRepository),
        RepositoryProvider.value(value: vehiclesRepository),
        RepositoryProvider.value(value: pendingOrdersRepository),
        RepositoryProvider.value(value: clientsRepository),
        RepositoryProvider.value(value: analyticsRepository),
        RepositoryProvider.value(value: qrCodeService),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => AuthBloc(
              authRepository: authRepository,
              userChecker: userChecker,
            )..add(const AuthStatusRequested()),
          ),
          BlocProvider(create: (_) => OrganizationContextCubit()),
          BlocProvider(
            create: (_) => OrgSelectorCubit(
              repository: organizationRepository,
            ),
          ),
        ],
        child: MaterialApp.router(
      title: 'Dash Mobile',
      theme: buildDashTheme(),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
