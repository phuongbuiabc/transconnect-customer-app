import '../../shared/widgets/adaptive_scaffold.dart';
import '../../features/places/data/places_repository.dart';
import '../../features/places/presentation/controllers/places_controller.dart';
import '../../features/places/presentation/screens/places_screen.dart';
import 'package:flutter/material.dart';
import 'package:transconnect_customer_app/app/session/customer_session_controller.dart';
import 'package:transconnect_customer_app/features/auth/presentation/screens/auth_screen.dart';
import 'package:transconnect_customer_app/features/home/presentation/screens/home_screen.dart';
import '../../features/booking/data/booking_repository.dart';
import '../../features/booking/models/booking_models.dart';
import '../../features/booking/presentation/controllers/my_bookings_controller.dart';
import '../../features/booking/presentation/screens/booking_detail_screen.dart';
import '../../features/booking/presentation/screens/my_bookings_screen.dart';
import '../../features/booking/presentation/screens/trip_search_screen.dart';
import '../../features/booking/presentation/widgets/quick_trip_search.dart';
import '../../features/booking/presentation/widgets/travel_insights_panel.dart';
import '../../features/booking/presentation/widgets/upcoming_trip_panel.dart';
import '../../features/places/models/transport_place.dart';
import 'package:transconnect_customer_app/features/account/presentation/screens/account_screen.dart';
import 'package:transconnect_customer_app/shared/widgets/brand.dart';
import 'package:transconnect_customer_app/shared/widgets/notice.dart';
import 'package:transconnect_customer_app/features/locations/data/locations_repository.dart';
import 'package:transconnect_customer_app/features/locations/presentation/controllers/locations_controller.dart';
import 'package:transconnect_customer_app/features/locations/presentation/screens/addresses_screen.dart';

class CustomerShell extends StatefulWidget {
  final CustomerSessionController api;
  const CustomerShell({super.key, required this.api});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  bool starting = true, loading = false;
  String? error;
  int tab = 0;
  late final placesRepository = PlacesRepository(widget.api.session);
  late final places = PlacesController(placesRepository);
  late final bookingRepository = BookingRepository(widget.api.session);
  late final bookings = MyBookingsController(bookingRepository);
  @override
  void initState() {
    super.initState();
    widget.api.addListener(changed);
    restore();
  }

  @override
  void dispose() {
    places.dispose();
    bookings.dispose();
    widget.api.removeListener(changed);
    super.dispose();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> restore() async {
    try {
      await widget.api.restore();
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => starting = false);
  }

  Future<void> reload() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await widget.api.load();
      if (mounted) setState(() => error = null);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn có thể đăng nhập lại bất cứ lúc nào.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.logout();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Phiên trên thiết bị đã xóa. Chưa xác nhận thu hồi phiên ở máy chủ.',
            ),
          ),
        );
      }
    }
    if (mounted) {
      setState(() {
        tab = 0;
        error = null;
      });
    }
  }

  Future<void> openBooking(Booking booking) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailScreen(
          repository: bookingRepository,
          code: booking.code,
          initial: booking,
        ),
      ),
    );
    if (mounted) bookings.load();
  }

  Future<void> findTrips({
    TransportPlace? from,
    TransportPlace? to,
    DateTime? day,
  }) async {
    final user = widget.api.user;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripSearchScreen(
          repository: bookingRepository,
          places: placesRepository,
          contactName: user?.fullName ?? '',
          contactPhone: user?.phoneNumber,
          initialFrom: from,
          initialTo: to,
          initialDay: day,
          onBooked: (booking) {
            setState(() => tab = 1);
            openBooking(booking);
          },
        ),
      ),
    );
    // Trang chủ và "Vé của tôi" đều hiển thị vé sắp đi.
    if (mounted) bookings.load();
  }

  /// Tra cứu điểm VieGo: chuyển từ tab riêng vào Tài khoản → Cá nhân.
  Future<void> openPlaces() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Tra cứu bến & điểm đón')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  PlacesScreen(
                    controller: places,
                    onOpenAddresses: openAddresses,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> openAddresses() async {
    final controller = LocationsController(
      LocationsRepository(widget.api.session),
    );
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AddressesScreen(controller: controller),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    if (starting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!api.signedIn) return AuthScreen(api: api, initialMessage: error);
    return AdaptiveScaffold(
      selectedIndex: tab,
      onSelected: (value) => setState(() => tab = value),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Trang chủ',
        ),
        NavigationDestination(
          icon: Icon(Icons.confirmation_number_outlined),
          selectedIcon: Icon(Icons.confirmation_number),
          label: 'Vé của tôi',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Tài khoản',
        ),
      ],
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      const Brand(),
                      const Spacer(),
                      IconButton(
                        onPressed: loading ? null : reload,
                        tooltip: 'Làm mới tài khoản',
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (loading) const LinearProgressIndicator(),
                  if (error != null) ...[
                    Notice(error!, failure: true),
                    TextButton(onPressed: reload, child: const Text('Thử lại')),
                    const SizedBox(height: 16),
                  ],
                  if (!api.profileLoaded)
                    const Notice(
                      'Chưa tải được tài khoản. Hãy kiểm tra kết nối và thử lại.',
                    ),
                  if (tab == 0)
                    HomeScreen(
                      api: api,
                      onOpenAccount: () => setState(() => tab = 2),
                      search: QuickTripSearch(
                        places: placesRepository,
                        onSearch: (from, to, day) =>
                            findTrips(from: from, to: to, day: day),
                      ),
                      upcoming: UpcomingTripPanel(
                        controller: bookings,
                        onOpenAll: () => setState(() => tab = 1),
                        onOpen: openBooking,
                      ),
                      insights: TravelInsightsPanel(
                        controller: bookings,
                        places: placesRepository,
                        onSearch: (from, to, day) =>
                            findTrips(from: from, to: to, day: day),
                      ),
                    )
                  else if (tab == 1)
                    MyBookingsScreen(
                      controller: bookings,
                      onFindTrips: findTrips,
                      onOpen: openBooking,
                    )
                  else
                    AccountScreen(
                      api: api,
                      onLogout: logout,
                      onOpenAddresses: openAddresses,
                      onOpenPlaces: openPlaces,
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
