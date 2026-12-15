import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_models.dart';
import '../state/app_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.currentUser!;
    final isDonor = user.role == AccountRole.donor;
    final wideLayout = MediaQuery.sizeOf(context).width >= 800;
    final pendingRequestCount = isDonor
        ? widget.controller.incomingRequests
            .where((request) => request.status == RequestStatus.pending)
            .length
        : widget.controller.outgoingRequests
            .where((request) => request.status == RequestStatus.pending)
            .length;
    final destinations = isDonor
        ? [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: _RequestBadge(
                count: pendingRequestCount,
                child: Icon(Icons.inbox_outlined),
              ),
              selectedIcon: _RequestBadge(
                count: pendingRequestCount,
                child: Icon(Icons.inbox),
              ),
              label: 'Requests',
            ),
            NavigationDestination(
              icon: Icon(Icons.volunteer_activism_outlined),
              selectedIcon: Icon(Icons.volunteer_activism),
              label: 'Availability',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ]
        : [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.manage_search),
              label: 'Find donors',
            ),
            NavigationDestination(
              icon: _RequestBadge(
                count: pendingRequestCount,
                child: Icon(Icons.assignment_outlined),
              ),
              selectedIcon: _RequestBadge(
                count: pendingRequestCount,
                child: Icon(Icons.assignment),
              ),
              label: 'My requests',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ];
    final pages = IndexedStack(
      index: _selectedTab,
      children: isDonor
          ? [
              _UserHomePage(
                controller: widget.controller,
                onOpenSection: (index) => setState(() => _selectedTab = index),
              ),
              _DonorInbox(controller: widget.controller),
              _AvailabilityPage(controller: widget.controller),
              _ProfilePage(controller: widget.controller),
            ]
          : [
              _UserHomePage(
                controller: widget.controller,
                onOpenSection: (index) => setState(() => _selectedTab = index),
              ),
              _FindDonorsPage(controller: widget.controller),
              _MyRequestsPage(controller: widget.controller),
              _ProfilePage(controller: widget.controller),
            ],
    );
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: pages,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB92F45), Color(0xFFE76576)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'pulse',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFF1C7CE), Color(0xFFE7D2C9)],
                ),
              ),
              child: Text(
                user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF8D2737),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: wideLayout
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedTab,
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map(
                        (destination) => NavigationRailDestination(
                          icon: destination.icon,
                          selectedIcon: destination.selectedIcon,
                          label: Text(destination.label),
                        ),
                      )
                      .toList(),
                  onDestinationSelected: (index) =>
                      setState(() => _selectedTab = index),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: wideLayout
          ? null
          : NavigationBar(
              selectedIndex: _selectedTab,
              destinations: destinations,
              onDestinationSelected: (index) =>
                  setState(() => _selectedTab = index),
            ),
    );
  }
}

class _RequestBadge extends StatelessWidget {
  const _RequestBadge({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: child,
      );
}

class _UserHomePage extends StatelessWidget {
  const _UserHomePage({
    required this.controller,
    required this.onOpenSection,
  });

  final AppController controller;
  final ValueChanged<int> onOpenSection;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final isDonor = user.role == AccountRole.donor;
    final incoming =
        isDonor ? controller.incomingRequests : const <DonationRequest>[];
    final outgoing =
        isDonor ? const <DonationRequest>[] : controller.outgoingRequests;
    final availableDonors = isDonor ? 0 : controller.availableDonors.length;
    final activeRequests = isDonor
        ? incoming
            .where((request) => request.status == RequestStatus.pending ||
                request.status == RequestStatus.accepted)
            .length
        : outgoing
            .where((request) => request.status == RequestStatus.pending ||
                request.status == RequestStatus.accepted)
            .length;
    final pinLabels = isDonor
        ? incoming.take(4).map((request) => request.bloodGroup).toList()
        : controller.availableDonors
            .take(4)
            .map((donor) => donor.bloodGroup)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        _PageHeading(
          eyebrow: 'SIMULATION OVERVIEW',
          title: 'Welcome, ${user.name.split(' ').first}',
          subtitle: isDonor
              ? 'Your local donation activity and availability.'
              : 'Find blood donors and follow your requests.',
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB92F45), Color(0xFFE76576)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isDonor
                          ? Icons.volunteer_activism
                          : Icons.search_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDonor
                              ? (user.isAvailable
                                  ? 'You are available'
                                  : 'You are taking a break')
                              : 'Donor search is ready',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isDonor
                              ? '${incoming.length} incoming request${incoming.length == 1 ? '' : 's'}'
                              : '$availableDonors available donor${availableDonors == 1 ? '' : 's'} nearby',
                          style: const TextStyle(
                            color: Color(0xFFFFE9EC),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => onOpenSection(1),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF982936),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(isDonor ? 'View requests' : 'Find a donor'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _HomeStatCard(
                icon: isDonor
                    ? Icons.inbox_outlined
                    : Icons.person_search_outlined,
                label: isDonor ? 'Incoming' : 'Donors',
                value: isDonor ? '${incoming.length}' : '$availableDonors',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HomeStatCard(
                icon: Icons.pending_actions_outlined,
                label: 'Active',
                value: '$activeRequests',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SimulatedMapCard(
          title: isDonor ? 'Requests around you' : 'Donors around you',
          location: user.location,
          pinLabels: pinLabels,
          activityCount: isDonor ? incoming.length : availableDonors,
          activityLabel: isDonor ? 'incoming request' : 'available donor',
        ),
      ],
    );
  }
}

class _HomeStatCard extends StatelessWidget {
  const _HomeStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF2DEDC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFFAD3140)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _DonorInbox extends StatelessWidget {
  const _DonorInbox({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final incoming = controller.incomingRequests;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const _PageHeading(
          eyebrow: 'YOUR DONOR PORTAL',
          title: 'Requests',
          subtitle: 'People nearby who could use your help.',
        ),
        const SizedBox(height: 16),
        _SimulatedMapCard(
          title: 'Your area at a glance',
          location: user.location,
          pinLabels:
              incoming.take(4).map((request) => request.bloodGroup).toList(),
          activityCount: incoming.length,
          activityLabel: 'incoming request',
        ),
        const SizedBox(height: 16),
        if (incoming.isEmpty)
          const _EmptyState(
            icon: Icons.inbox_outlined,
            title: 'All quiet for now',
            message: 'New donation requests will appear here.',
          )
        else
          for (final request in incoming)
            _IncomingRequestCard(
              request: request,
              controller: controller,
            ),
      ],
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  const _IncomingRequestCard({
    required this.request,
    required this.controller,
  });

  final DonationRequest request;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final isPending = request.status == RequestStatus.pending;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _BloodBadge(group: request.bloodGroup),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.requesterName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        '${request.location} · ${_dateLabel(request.createdAt)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: request.status),
              ],
            ),
            const SizedBox(height: 14),
            _DetailLine(icon: Icons.local_hospital_outlined, text: request.hospital),
            if (request.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailLine(icon: Icons.notes, text: request.note),
            ],
            if (request.status == RequestStatus.accepted) ...[
              const SizedBox(height: 8),
              _DetailLine(
                icon: Icons.phone_outlined,
                text: request.requesterPhone,
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => controller.updateRequestStatus(
                        request.id,
                        RequestStatus.declined,
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => controller.updateRequestStatus(
                        request.id,
                        RequestStatus.accepted,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ] else if (request.status == RequestStatus.accepted) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => controller.updateRequestStatus(
                    request.id,
                    RequestStatus.completed,
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Mark donation complete'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AvailabilityPage extends StatelessWidget {
  const _AvailabilityPage({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const _PageHeading(
          eyebrow: 'YOUR DONOR PORTAL',
          title: 'Availability',
          subtitle: 'You choose when people can find you.',
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: user.isAvailable
                        ? const Color(0xFFE1EFE8)
                        : const Color(0xFFF0EBE6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    user.isAvailable
                        ? Icons.volunteer_activism
                        : Icons.pause_circle_outline,
                    color: user.isAvailable
                        ? const Color(0xFF34786F)
                        : const Color(0xFF756D65),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.isAvailable ? 'Available to be contacted' : 'Taking a break',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.isAvailable
                            ? 'Your profile appears in donor searches.'
                            : 'Your profile is hidden from donor searches.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              height: 1.4,
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: user.isAvailable,
                  onChanged: controller.setAvailability,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const _InfoBanner(
          icon: Icons.info_outline,
          text:
              'Only accept requests when it feels right for you. Donation eligibility is determined by a qualified medical professional.',
        ),
      ],
    );
  }
}

class _FindDonorsPage extends StatefulWidget {
  const _FindDonorsPage({required this.controller});

  final AppController controller;

  @override
  State<_FindDonorsPage> createState() => _FindDonorsPageState();
}

class _FindDonorsPageState extends State<_FindDonorsPage> {
  static const _anyBloodGroup = 'Any blood group';

  final _searchController = TextEditingController();
  late String _bloodGroup;

  @override
  void initState() {
    super.initState();
    _bloodGroup = widget.controller.currentUser!.bloodGroup;
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = normalizeSearchText(_searchController.text);
    final userLocation =
        normalizeSearchText(widget.controller.currentUser!.location);
    final matches = widget.controller.availableDonors.where((donor) {
      final sameGroup =
          _bloodGroup == _anyBloodGroup || donor.bloodGroup == _bloodGroup;
      final matchesSearch = query.isEmpty ||
          normalizeSearchText(donor.location).contains(query) ||
          normalizeSearchText(donor.name).contains(query);
      return sameGroup && matchesSearch;
    }).toList()
      ..sort((a, b) {
        final aSameArea = normalizeSearchText(a.location) == userLocation;
        final bSameArea = normalizeSearchText(b.location) == userLocation;
        if (aSameArea != bSameArea) return aSameArea ? -1 : 1;
        return a.name.compareTo(b.name);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const _PageHeading(
          eyebrow: 'RECIPIENT PORTAL',
          title: 'Find a donor',
          subtitle:
              'Search available donors by blood group and area. Donors in your area appear first.',
        ),
        const SizedBox(height: 18),
        _SimulatedMapCard(
          title: 'Donors around you',
          location: widget.controller.currentUser!.location,
          pinLabels: matches.take(4).map((donor) => donor.bloodGroup).toList(),
          activityCount: matches.length,
          activityLabel: 'available donor',
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<String>(
          initialValue: _bloodGroup,
          decoration: const InputDecoration(
            labelText: 'Blood group',
            prefixIcon: Icon(Icons.bloodtype_outlined),
          ),
          items: [_anyBloodGroup, ...bloodGroups]
              .map((group) => DropdownMenuItem(value: group, child: Text(group)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _bloodGroup = value);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _searchController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search donors by name or area',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: _searchController.clear,
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '${matches.length} ${matches.length == 1 ? 'donor' : 'donors'} available',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 10),
        if (matches.isEmpty)
          _EmptyState(
            icon: Icons.person_search_outlined,
            title: 'No donors found',
            message: query.isNotEmpty
                ? 'Try another name or area, or clear your search to see all matching donors.'
                : 'Try another blood group or check back later. You can add a donor profile from the profile tab on this device.',
          )
        else
          for (final donor in matches)
            _DonorCard(
              donor: donor,
                hasActiveRequest: widget.controller
                    .hasActiveRequestWithDonor(donor.id),
              onRequest: () => _showRequestDialog(context, donor),
            ),
      ],
    );
  }

  Future<void> _showRequestDialog(BuildContext context, AppUser donor) async {
    final formKey = GlobalKey<FormState>();
    final hospitalController = TextEditingController();
    final locationController = TextEditingController(
      text: widget.controller.currentUser!.location,
    );
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Contact ${donor.name.split(' ').first}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: hospitalController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Hospital or clinic',
                  prefixIcon: Icon(Icons.local_hospital_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a hospital or clinic'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: locationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'City or area',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a location'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: noteController,
                maxLines: 2,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Short note (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Send request'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final created = await widget.controller.createRequest(
        donor: donor,
        hospital: hospitalController.text,
        location: locationController.text,
        note: noteController.text,
      );
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              created
                  ? 'Request sent to the donor.'
                  : 'Request not sent. This donor may already have an active request from you.',
            ),
          ),
        );
      }
    }
    hospitalController.dispose();
    locationController.dispose();
    noteController.dispose();
  }
}

class _DonorCard extends StatelessWidget {
  const _DonorCard({
    required this.donor,
    required this.hasActiveRequest,
    required this.onRequest,
  });

  final AppUser donor;
  final bool hasActiveRequest;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _BloodBadge(group: donor.bloodGroup),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          donor.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 3),
                        _DetailLine(
                          icon: Icons.location_on_outlined,
                          text: donor.location,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.circle, size: 10, color: Color(0xFF34786F)),
                  const SizedBox(width: 5),
                  const Text(
                    'Available',
                    style: TextStyle(
                      color: Color(0xFF34786F),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: hasActiveRequest ? null : onRequest,
                  icon: Icon(
                    hasActiveRequest
                        ? Icons.check_circle_outline
                        : Icons.send_outlined,
                    size: 18,
                  ),
                  label: Text(
                    hasActiveRequest ? 'Request already active' : 'Send a request',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _MyRequestsPage extends StatelessWidget {
  const _MyRequestsPage({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final outgoing = controller.outgoingRequests;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const _PageHeading(
          eyebrow: 'RECIPIENT PORTAL',
          title: 'My requests',
          subtitle: 'Keep track of responses and next steps.',
        ),
        const SizedBox(height: 16),
        if (outgoing.isEmpty)
          const _EmptyState(
            icon: Icons.assignment_outlined,
            title: 'No requests yet',
            message: 'When you contact a donor, your request will show up here.',
          )
        else
          for (final request in outgoing)
            _OutgoingRequestCard(request: request, controller: controller),
      ],
    );
  }
}

class _OutgoingRequestCard extends StatelessWidget {
  const _OutgoingRequestCard({
    required this.request,
    required this.controller,
  });

  final DonationRequest request;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final donor = controller.userById(request.donorId);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _BloodBadge(group: request.bloodGroup),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donor?.name ?? 'Donor profile unavailable',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        '${request.hospital} · ${_dateLabel(request.createdAt)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: request.status),
              ],
            ),
            if (request.status == RequestStatus.accepted && donor != null) ...[
              const Divider(height: 24),
              _DetailLine(icon: Icons.phone_outlined, text: donor.phone),
              _DetailLine(
                icon: Icons.location_on_outlined,
                text: '${donor.name} · ${donor.location}',
              ),
            ],
            if (request.status == RequestStatus.pending) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => controller.updateRequestStatus(
                    request.id,
                    RequestStatus.cancelled,
                  ),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Cancel request'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        const _PageHeading(
          eyebrow: 'ACCOUNT',
          title: 'Your profile',
          subtitle: 'Your contact details are shared only after a request is accepted.',
        ),
        const SizedBox(height: 18),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Appearance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a theme or follow your device setting.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {controller.themeMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) async {
                      final saved =
                          await controller.setThemeMode(selection.first);
                      if (!saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Theme preference could not be saved.'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFBD4552), Color(0xFF982936)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFFDDE0), width: 3),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF982936),
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.role == AccountRole.donor ? 'Blood donor' : 'Recipient',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.bloodGroup,
                    style: const TextStyle(
                      color: Color(0xFF982936),
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Personal details',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        if (user.email != null) ...[
          _ProfileDetailTile(
            icon: Icons.email_rounded,
            label: 'Verified email',
            value: user.email!,
          ),
          const SizedBox(height: 8),
        ],
        _ProfileDetailTile(
          icon: Icons.phone_rounded,
          label: 'Phone number',
          value: user.phone,
        ),
        const SizedBox(height: 8),
        _ProfileDetailTile(
          icon: Icons.location_on_rounded,
          label: 'Location',
          value: user.location,
        ),
        const SizedBox(height: 8),
        _ProfileDetailTile(
          icon: Icons.bloodtype_rounded,
          label: 'Blood group',
          value: user.bloodGroup,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _editProfile(context, user),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit personal details'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF2DEDC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: Color(0xFFAD3140),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account ID',
                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(
                      user.id,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy account ID',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: user.id));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account ID copied')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 20),
                color: const Color(0xFFAD3140),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => _showProfiles(context),
          icon: const Icon(Icons.switch_account_outlined),
          label: const Text('Switch account'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _InfoBanner(
          icon: Icons.health_and_safety_outlined,
          text:
              'Pulse helps people connect. A hospital or qualified medical professional must confirm blood type, eligibility, and arrangements.',
        ),
      ],
    );
  }

  Future<void> _editProfile(BuildContext context, AppUser user) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    final locationController = TextEditingController(text: user.location);
    var selectedBloodGroup = user.bloodGroup;
    var updated = false;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Edit personal details'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Full name'),
                        validator: (value) =>
                            value == null || value.trim().length < 2
                                ? 'Enter your name'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration:
                            const InputDecoration(labelText: 'Phone number'),
                        validator: (value) =>
                            value == null || !isValidPhoneNumber(value)
                                ? 'Enter a valid contact number'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locationController,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            const InputDecoration(labelText: 'City or area'),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter your city or area'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedBloodGroup,
                        decoration:
                            const InputDecoration(labelText: 'Blood group'),
                        items: bloodGroups
                            .map((group) => DropdownMenuItem(
                                  value: group,
                                  child: Text(group),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => selectedBloodGroup = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Save changes'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true) return;

      updated = await controller.updateProfile(
        name: nameController.text,
        phone: phoneController.text,
        location: locationController.text,
        bloodGroup: selectedBloodGroup,
      );
    } finally {
      nameController.dispose();
      phoneController.dispose();
      locationController.dispose();
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated
              ? 'Profile details updated.'
              : 'Profile details could not be updated. Check the information and try again.',
        ),
      ),
    );
  }

  Future<void> _showProfiles(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Log out',
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can log in with another account ID or create a new profile after logging out.',
                  style: TextStyle(height: 1.4),
                  ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    controller.signOut();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SimulatedMapCard extends StatelessWidget {
  const _SimulatedMapCard({
    required this.title,
    required this.location,
    required this.pinLabels,
    required this.activityCount,
    required this.activityLabel,
  });

  static const _activityPinPositions = [
    Offset(0.23, 0.30),
    Offset(0.78, 0.27),
    Offset(0.76, 0.75),
    Offset(0.28, 0.76),
  ];

  final String title;
  final String location;
  final List<String> pinLabels;
  final int activityCount;
  final String activityLabel;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F0E7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'DEMO MAP',
                      style: TextStyle(
                        color: Color(0xFF34786F),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 172,
                child: LayoutBuilder(
                  builder: (context, constraints) => ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: _MapSimulationPainter(),
                          size: Size.infinite,
                        ),
                        Positioned(
                          left: constraints.maxWidth * 0.50 - 17,
                          top: constraints.maxHeight * 0.52 - 17,
                          child: const _MapHomePin(),
                        ),
                        for (var index = 0;
                            index < pinLabels.length &&
                                index < _activityPinPositions.length;
                            index++)
                          Positioned(
                            left: constraints.maxWidth *
                                    _activityPinPositions[index].dx -
                                17,
                            top: constraints.maxHeight *
                                    _activityPinPositions[index].dy -
                                17,
                            child: _MapActivityPin(label: pinLabels[index]),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 17,
                    color: Color(0xFFAD3140),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  Text(
                    '$activityCount '
                    '$activityLabel${activityCount == 1 ? '' : 's'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Illustrative only · no live location data',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
}

class _MapHomePin extends StatelessWidget {
  const _MapHomePin();

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFF34786F),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(Icons.home_rounded, color: Colors.white, size: 17),
      );
}

class _MapActivityPin extends StatelessWidget {
  const _MapActivityPin({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFAD3140),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class _MapSimulationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFFEAF0E5));

    final parkPaint = Paint()..color = const Color(0xFFD8E8D2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.04,
          size.height * 0.08,
          size.width * 0.25,
          size.height * 0.22,
        ),
        const Radius.circular(12),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.68,
          size.height * 0.42,
          size.width * 0.28,
          size.height * 0.24,
        ),
        const Radius.circular(14),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.10,
          size.height * 0.70,
          size.width * 0.25,
          size.height * 0.22,
        ),
        const Radius.circular(14),
      ),
      parkPaint,
    );

    final roadPaint = Paint()
      ..color = const Color(0xFFFFFEFA)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 17;
    final roadOne = Path()
      ..moveTo(-size.width * 0.08, size.height * 0.43)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.15,
        size.width * 0.58,
        size.height * 0.82,
        size.width * 1.08,
        size.height * 0.47,
      );
    final roadTwo = Path()
      ..moveTo(size.width * 0.44, -size.height * 0.10)
      ..cubicTo(
        size.width * 0.36,
        size.height * 0.30,
        size.width * 0.72,
        size.height * 0.63,
        size.width * 0.58,
        size.height * 1.10,
      );
    canvas
      ..drawPath(roadOne, roadPaint)
      ..drawPath(roadTwo, roadPaint);

    final streetPaint = Paint()
      ..color = const Color(0xFFD5DED0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var index = 1; index < 5; index++) {
      final x = size.width * index / 5;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.width * 0.08, size.height),
        streetPaint,
      );
    }
    for (var index = 1; index < 4; index++) {
      final y = size.height * index / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y - size.height * 0.04),
        streetPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MapSimulationPainter oldDelegate) => false;
}

class _ProfileDetailTile extends StatelessWidget {
  const _ProfileDetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F1EC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFFAD3140), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              eyebrow,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFAD3140), size: 30),
            const SizedBox(height: 10),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.45,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
}

class _BloodBadge extends StatelessWidget {
  const _BloodBadge({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF5E2E0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          group,
          style: const TextStyle(
            color: Color(0xFFA83240),
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      RequestStatus.accepted || RequestStatus.completed => const Color(0xFF34786F),
      RequestStatus.pending => const Color(0xFF98651C),
      RequestStatus.declined || RequestStatus.cancelled => const Color(0xFF756D65),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: const Color(0xFF77716B)),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF514B45),
                      height: 1.4,
                    ),
              ),
            ),
          ],
        ),
      );
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 19,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.45,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      );
}

String _dateLabel(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  if (local.year == now.year && local.month == now.month && local.day == now.day) {
    return 'Today';
  }
  return '${local.day}/${local.month}/${local.year}';
}