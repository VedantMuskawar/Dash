import 'package:core_bloc/core_bloc.dart';
import 'package:dash_mobile/domain/entities/organization_role.dart';
import 'package:dash_mobile/presentation/blocs/roles/roles_cubit.dart';
import 'package:dash_mobile/presentation/widgets/page_workspace_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class RolesPage extends StatelessWidget {
  const RolesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<RolesCubit, RolesState>(
      listener: (context, state) {
        if (state.status == ViewStatus.failure && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message!)),
          );
        }
      },
      child: PageWorkspaceLayout(
        title: 'Roles',
        currentIndex: 4,
        onNavTap: (value) => context.go('/home', extra: value),
        onBack: () => context.go('/home'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6F4BFF), Color(0xFF5A3FE0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6F4BFF).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openRoleDialog(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Add New Role',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            BlocBuilder<RolesCubit, RolesState>(
              builder: (context, state) {
                if (state.status == ViewStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.roles.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      'No roles yet. Tap “Add Role” to create one.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.roles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final role = state.roles[index];
                    return _RoleTile(
                      role: role,
                      onEdit: () => _openRoleDialog(context, role: role),
                      onDelete: () =>
                          context.read<RolesCubit>().deleteRole(role.id),
                      child: _RolePermissionsPanel(role: role),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRoleDialog(
    BuildContext context, {
    OrganizationRole? role,
  }) async {
    final cubit = context.read<RolesCubit>();
    await showDialog(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: cubit,
        child: _RoleDialog(role: role),
      ),
    );
  }
}

class _RoleTile extends StatefulWidget {
  const _RoleTile({
    required this.role,
    required this.onEdit,
    required this.onDelete,
    required this.child,
  });

  final OrganizationRole role;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_RoleTile> createState() => _RoleTileState();
}

class _RoleTileState extends State<_RoleTile> with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A1A2A),
            const Color(0xFF11111B),
            const Color(0xFF0D0D14),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isExpanded ? const Color(0xFF6F4BFF).withOpacity(0.3) : Colors.white10,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                  if (_isExpanded) {
                    _controller.forward();
                  } else {
                    _controller.reverse();
                  }
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _hexToColor(role.colorHex),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _hexToColor(role.colorHex).withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        role.isAdmin ? Icons.shield : Icons.badge,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  role.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                    letterSpacing: 0.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (role.isAdmin) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4CAF50).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFF4CAF50),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Text(
                                    'ADMIN',
                                    style: TextStyle(
                                      color: Color(0xFF4CAF50),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ActionButton(
                          icon: Icons.edit_outlined,
                          color: const Color(0xFF6F4BFF),
                          onPressed: widget.onEdit,
                        ),
                        const SizedBox(width: 8),
                        _ActionButton(
                          icon: Icons.delete_outline,
                          color: Colors.redAccent,
                          onPressed: widget.onDelete,
                        ),
                        const SizedBox(width: 8),
                        RotationTransition(
                          turns: _rotationAnimation,
                          child: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white54,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A12).withOpacity(0.5),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: widget.child,
            ),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: color,
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _RolePermissionsPanel extends StatelessWidget {
  const _RolePermissionsPanel({required this.role});

  final OrganizationRole role;

  bool get _isAdmin => role.isAdmin;

  @override
  Widget build(BuildContext context) {
    if (_isAdmin) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF4CAF50).withOpacity(0.15),
              const Color(0xFF4CAF50).withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.verified,
                color: Color(0xFF4CAF50),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Full Access Granted',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Admins have unrestricted access to all sections and pages.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionCard(
          title: 'Navigation Sections',
          icon: Icons.dashboard_outlined,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildSectionChip(context, 'pendingOrders', 'Pending Orders', Icons.pending_actions),
              _buildSectionChip(context, 'scheduleOrders', 'Schedule', Icons.schedule),
              _buildSectionChip(context, 'ordersMap', 'Order Map', Icons.map_outlined),
              _buildSectionChip(context, 'analyticsDashboard', 'Analytics', Icons.analytics_outlined),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Page Permissions',
          icon: Icons.lock_outline,
          child: Column(
            children: [
              _buildPageRow(context, 'products', 'Products', Icons.inventory_2_outlined),
              const SizedBox(height: 16),
              _buildPageRow(context, 'employees', 'Employees', Icons.people_outline),
              const SizedBox(height: 16),
              _buildPageRow(context, 'users', 'Users', Icons.person_outline),
              const SizedBox(height: 16),
              _buildPageRow(context, 'zonesCity', 'Zones • City', Icons.location_city_outlined),
              const SizedBox(height: 16),
              _buildPageRow(context, 'zonesRegion', 'Zones • Region', Icons.map_outlined),
              const SizedBox(height: 16),
              _buildPageRow(context, 'zonesPrice', 'Zones • Price', Icons.attach_money_outlined),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionChip(BuildContext context, String key, String label, IconData icon) {
    final enabled = role.permissions.canAccessSection(key);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isAdmin
            ? null
            : () => _updateSectionPermission(context, key, !enabled),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: enabled
                ? const Color(0xFF4CAF50).withOpacity(0.2)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled
                  ? const Color(0xFF4CAF50)
                  : Colors.white.withOpacity(0.1),
              width: enabled ? 1.5 : 1,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: enabled ? const Color(0xFF4CAF50) : Colors.white54,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: enabled ? Colors.white : Colors.white70,
                  fontWeight: enabled ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              if (enabled) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: Color(0xFF4CAF50),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageRow(BuildContext context, String pageKey, String label, IconData icon) {
    final perms = role.permissions.permissionFor(pageKey) ?? const PageCrudPermissions();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6F4BFF).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: const Color(0xFF6F4BFF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CrudPermissionChip(
                  label: 'Create',
                  icon: Icons.add_circle_outline,
                  selected: perms.create,
                  disabled: _isAdmin,
                  onSelected: (value) => _updatePagePermission(
                    context,
                    pageKey,
                    _CrudAction.create,
                    value,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CrudPermissionChip(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  selected: perms.edit,
                  disabled: _isAdmin,
                  onSelected: (value) => _updatePagePermission(
                    context,
                    pageKey,
                    _CrudAction.edit,
                    value,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CrudPermissionChip(
                  label: 'Delete',
                  icon: Icons.delete_outline,
                  selected: perms.delete,
                  disabled: _isAdmin,
                  onSelected: (value) => _updatePagePermission(
                    context,
                    pageKey,
                    _CrudAction.delete,
                    value,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _updateSectionPermission(
    BuildContext context,
    String key,
    bool enabled,
  ) {
    final updatedSections = Map<String, bool>.from(role.permissions.sections);
    updatedSections[key] = enabled;

    final updatedRole = role.copyWith(
      permissions: role.permissions.copyWith(sections: updatedSections),
    );
    context.read<RolesCubit>().updateRole(updatedRole);
  }

  void _updatePagePermission(
    BuildContext context,
    String key,
    _CrudAction action,
    bool enabled,
  ) {
    final pages =
        Map<String, PageCrudPermissions>.from(role.permissions.pages);
    
    // Use the key directly (zonesCity, zonesRegion, zonesPrice are stored directly)
    final current = pages[key] ?? const PageCrudPermissions();

    final updatedPerms = current.copyWith(
      create: action == _CrudAction.create ? enabled : current.create,
      edit: action == _CrudAction.edit ? enabled : current.edit,
      delete: action == _CrudAction.delete ? enabled : current.delete,
    );

    pages[key] = updatedPerms;

    final updatedRole = role.copyWith(
      permissions: role.permissions.copyWith(pages: pages),
    );
    context.read<RolesCubit>().updateRole(updatedRole);
  }
}

enum _CrudAction { create, edit, delete }

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A1A2A).withOpacity(0.8),
            const Color(0xFF11111B).withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6F4BFF).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF6F4BFF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _CrudPermissionChip extends StatelessWidget {
  const _CrudPermissionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
    this.disabled = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool disabled;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : () => onSelected(!selected),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF6F4BFF).withOpacity(0.2)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? const Color(0xFF6F4BFF)
                  : Colors.white.withOpacity(0.1),
              width: selected ? 1.5 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF6F4BFF).withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? const Color(0xFF6F4BFF)
                    : Colors.white54,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
              if (selected) ...[
                const SizedBox(height: 2),
                const Icon(
                  Icons.check_circle,
                  size: 12,
                  color: Color(0xFF6F4BFF),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleDialog extends StatefulWidget {
  const _RoleDialog({this.role});

  final OrganizationRole? role;

  @override
  State<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<_RoleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  SalaryType _salaryType = SalaryType.salaryMonthly;
  late String _colorHex;
  bool _isSubmitting = false;

  static const _colorOptions = [
    '#6F4BFF',
    '#5AD8A4',
    '#FFC857',
    '#FF6B6B',
    '#4BD6FF',
  ];

  @override
  void initState() {
    super.initState();
    final role = widget.role;
    _titleController = TextEditingController(text: role?.title ?? '');
    _salaryType = role?.salaryType ?? SalaryType.salaryMonthly;
    _colorHex = role?.colorHex ?? _colorOptions.first;

  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.role != null;
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = (screenWidth * 0.9).clamp(400.0, 600.0);
    
    return AlertDialog(
      backgroundColor: const Color(0xFF11111B),
      title: Text(
        isEditing ? 'Edit Role' : 'Add Role',
        style: const TextStyle(color: Colors.white),
      ),
      content: SizedBox(
        width: dialogWidth,
        child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Role title'),
                enabled: !isEditing,
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Enter a role title'
                        : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SalaryType>(
                value: _salaryType,
                dropdownColor: const Color(0xFF1B1B2C),
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Salary type'),
                onChanged: (value) {
                  if (value != null) setState(() => _salaryType = value);
                },
                items: const [
                  DropdownMenuItem(
                    value: SalaryType.salaryMonthly,
                    child: Text('Salary Monthly'),
                  ),
                  DropdownMenuItem(
                    value: SalaryType.wages,
                    child: Text('Wages'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ColorSelector(
                colors: _colorOptions,
                selected: _colorHex,
                onSelected: (value) => setState(() => _colorHex = value),
              ),
            ],
          ),
        ),
      ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () async {
                  if (!(_formKey.currentState?.validate() ?? false)) return;

                  setState(() => _isSubmitting = true);

                  try {
                    final role = OrganizationRole(
                      id: widget.role?.id ??
                          DateTime.now().millisecondsSinceEpoch.toString(),
                      title: _titleController.text.trim(),
                      salaryType: _salaryType,
                      colorHex: _colorHex,
                      permissions: widget.role?.permissions ?? const RolePermissions(),
                    );
                    final cubit = context.read<RolesCubit>();
                    if (isEditing) {
                      await cubit.updateRole(role);
                    } else {
                      await cubit.createRole(role);
                    }
                    if (mounted) {
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to ${isEditing ? 'update' : 'create'} role: ${e.toString()}',
                          ),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isSubmitting = false);
                    }
                  }
                },
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(isEditing ? 'Save' : 'Create'),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFF1B1B2C),
      labelStyle: const TextStyle(color: Colors.white70),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _ColorSelector extends StatelessWidget {
  const _ColorSelector({
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  final List<String> colors;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Accent Color',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: colors.map((color) {
            final isActive = color == selected;
            return GestureDetector(
              onTap: () => onSelected(color),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _hexToColor(color),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive ? Colors.white : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: isActive
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

Color _hexToColor(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}

