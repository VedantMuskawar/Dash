import 'package:dash_mobile/data/services/client_service.dart';
import 'package:dash_mobile/presentation/widgets/page_workspace_layout.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ClientDetailPage extends StatefulWidget {
  const ClientDetailPage({super.key, required this.client});

  final ClientRecord client;

  @override
  State<ClientDetailPage> createState() => _ClientDetailPageState();
}

class _ClientDetailPageState extends State<ClientDetailPage> {
  late final PageController _pageController;
  final ClientService _clientService = ClientService();
  double _currentPage = 0;
  late String _primaryPhone;
  late List<_PrimaryContactOption> _primaryOptions;

  @override
  void initState() {
    super.initState();
    _primaryPhone = widget.client.primaryPhone ??
        (widget.client.phones.isNotEmpty
            ? widget.client.phones.first['number'] as String
            : '-');
    _primaryOptions = _buildPrimaryOptions(widget.client);
    _pageController = PageController()
      ..addListener(() {
        setState(() {
          _currentPage = _pageController.page ?? 0;
        });
      });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = widget.client;
    return PageWorkspaceLayout(
      title: 'Client Details',
      currentIndex: 4,
      onBack: () => context.pop(),
      onNavTap: (value) => context.go('/home', extra: value),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ClientHeader(
            name: client.name,
            phone: _primaryPhone,
            onEdit: _selectPrimaryContact,
            onDelete: _confirmDelete,
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final media = MediaQuery.of(context);
              final screenHeight = media.size.height;
              // Calculate available height: screen height minus status bar, header, nav, and padding
              final availableHeight = screenHeight - media.padding.top - 72 - media.padding.bottom - 80 - 24 - 48;
              // Reserve space for header section (120px) + spacing (16px) + indicator (24px) + scroll padding (48px)
              final pageViewHeight = (availableHeight - 120 - 16 - 24 - 48).clamp(300.0, 500.0);
              
              return Column(
                children: [
          SizedBox(
                    height: pageViewHeight,
                  child: PageView(
                    controller: _pageController,
                    children: const [
                      _OverviewSection(),
                      _PendingOrdersSection(),
                      _AnalyticsSection(),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _DetailPageIndicator(
                  pageCount: 3,
                  currentIndex: _currentPage,
                ),
              ],
              );
            },
          ),
        ],
      ),
    );
  }

  List<_PrimaryContactOption> _buildPrimaryOptions(ClientRecord client) {
    final options = <_PrimaryContactOption>[];
    final seen = <String>{};

    for (final contact in client.contacts) {
      final phone = contact.phone;
      if (phone.isEmpty || !seen.add(phone)) continue;
      options.add(
        _PrimaryContactOption(
          label: contact.name.isNotEmpty ? contact.name : phone,
          phone: phone,
          subtitle: contact.description,
        ),
      );
    }

    for (final entry in client.phones) {
      final phone = (entry['number'] as String?) ?? '';
      if (phone.isEmpty || !seen.add(phone)) continue;
      options.add(
        _PrimaryContactOption(
          label: phone,
          phone: phone,
        ),
      );
    }

    return options;
  }

  Future<void> _selectPrimaryContact() async {
    final options = _primaryOptions.isNotEmpty
        ? _primaryOptions
        : _buildPrimaryOptions(widget.client);
    if (options.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts available to assign.')),
      );
      return;
    }

    final selected = await showModalBottomSheet<_PrimaryContactOption>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _PrimaryContactSheet(
        options: options,
        currentPhone: _primaryPhone,
      ),
    );

    if (selected == null || selected.phone == _primaryPhone) {
      return;
    }

    await _updatePrimaryPhone(selected.phone);
  }

  Future<void> _updatePrimaryPhone(String newPhone) async {
    try {
      await _clientService.updatePrimaryPhone(
        clientId: widget.client.id,
        newPhone: newPhone,
      );
      if (!mounted) return;
      final updatedOptions = [..._primaryOptions];
      final index =
          updatedOptions.indexWhere((option) => option.phone == newPhone);
      if (index == -1) {
        updatedOptions.add(
          _PrimaryContactOption(label: newPhone, phone: newPhone),
        );
      }
      setState(() {
        _primaryPhone = newPhone;
        _primaryOptions = updatedOptions;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Primary number updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update number: $error')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _DeleteClientSheet(
        clientName: widget.client.name,
      ),
    );

    if (confirm != true) return;

    try {
      await _clientService.deleteClient(widget.client.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client deleted.')),
      );
      context.go('/clients');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete client: $error')),
      );
    }
  }
}

class _ClientHeader extends StatelessWidget {
  const _ClientHeader({
    required this.name,
    required this.phone,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final String phone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF352E65), Color(0xFF1B1B2C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.white70),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Primary: $phone',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryContactOption {
  const _PrimaryContactOption({
    required this.label,
    required this.phone,
    this.subtitle,
  });

  final String label;
  final String phone;
  final String? subtitle;
}

class _PrimaryContactSheet extends StatelessWidget {
  const _PrimaryContactSheet({
    required this.options,
    required this.currentPhone,
  });

  final List<_PrimaryContactOption> options;
  final String currentPhone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: const BoxDecoration(
        color: Color(0xFF1B1B2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Select Primary Contact',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: options.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = option.phone == currentPhone;
                return ListTile(
                  tileColor: const Color(0xFF131324),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSelected
                        ? const Color(0xFF6F4BFF)
                        : const Color(0xFF2A2A3D),
                    child: Text(
                      option.label.isNotEmpty ? option.label[0] : '?',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    option.label,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    option.subtitle != null && option.subtitle!.isNotEmpty
                        ? '${option.phone} • ${option.subtitle}'
                        : option.phone,
                    style: const TextStyle(color: Colors.white54),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Colors.white70)
                      : null,
                  onTap: () => Navigator.pop(context, option),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteClientSheet extends StatelessWidget {
  const _DeleteClientSheet({required this.clientName});

  final String clientName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: const BoxDecoration(
        color: Color(0xFF1B1B2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Text(
              'Delete client',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'This will permanently remove $clientName and all related analytics. This action cannot be undone.',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFED5A5A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete client'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection();

  @override
  Widget build(BuildContext context) {
    return _SectionScaffold(
      title: 'Client Overview',
      child: const Center(
        child: Text(
          'Client overview coming soon.',
          style: TextStyle(color: Colors.white54),
        ),
      ),
    );
  }
}

class _PendingOrdersSection extends StatelessWidget {
  const _PendingOrdersSection();

  @override
  Widget build(BuildContext context) {
    return _SectionScaffold(
      title: 'Pending Orders',
      child: const Center(
        child: Text(
          'Pending orders will appear here.',
          style: TextStyle(color: Colors.white54),
        ),
      ),
    );
  }
}

class _AnalyticsSection extends StatelessWidget {
  const _AnalyticsSection();

  @override
  Widget build(BuildContext context) {
    return _SectionScaffold(
      title: 'Analytics',
      child: const Center(
        child: Text(
          'Analytics dashboard coming soon.',
          style: TextStyle(color: Colors.white54),
        ),
      ),
    );
  }
}

class _SectionScaffold extends StatelessWidget {
  const _SectionScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1B2C),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DetailPageIndicator extends StatelessWidget {
  const _DetailPageIndicator({
    required this.pageCount,
    required this.currentIndex,
  });

  final int pageCount;
  final double currentIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        pageCount,
        (index) {
          final isActive = currentIndex.round() == index;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 18 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF6F4BFF) : Colors.white24,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }
}

