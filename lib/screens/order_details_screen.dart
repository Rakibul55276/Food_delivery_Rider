import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/order_service.dart';

class OrderDetailsScreen extends StatefulWidget {
  final dynamic order;

  const OrderDetailsScreen({
    super.key,
    required this.order,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late Map<String, dynamic> order;

  bool actionLoading = false;

  Position? currentPosition;
  StreamSubscription<Position>? positionStream;

  @override
  void initState() {
    super.initState();
    order = Map<String, dynamic>.from(widget.order);
    startLocationTracking();
  }

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
  }

  Future<void> startLocationTracking() async {
    final permissionOk = await handlePermission();

    if (!permissionOk) return;

    currentPosition = await Geolocator.getCurrentPosition();

    await OrderService.updateLocation(
      latitude: currentPosition!.latitude,
      longitude: currentPosition!.longitude,
    );

    positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((position) async {
      currentPosition = position;

      await OrderService.updateLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (mounted) setState(() {});
    });

    if (mounted) setState(() {});
  }

  Future<bool> handlePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      showMessage('Please enable location service');
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      showMessage('Location permission required');
      return false;
    }

    return true;
  }

  double? toDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString());
  }

  double? get restaurantLat => toDouble(order['restaurant']?['latitude']);
  double? get restaurantLng => toDouble(order['restaurant']?['longitude']);

  double? get customerLat => toDouble(order['latitude']);
  double? get customerLng => toDouble(order['longitude']);

  bool get hasRestaurantLocation =>
      restaurantLat != null && restaurantLng != null;

  bool get hasCustomerLocation => customerLat != null && customerLng != null;

  String get riderStatus => order['rider_status']?.toString() ?? '';

  double? distanceTo({
    required double? lat,
    required double? lng,
  }) {
    if (currentPosition == null || lat == null || lng == null) return null;

    return Geolocator.distanceBetween(
      currentPosition!.latitude,
      currentPosition!.longitude,
      lat,
      lng,
    );
  }

  double? get distanceToRestaurant => distanceTo(
    lat: restaurantLat,
    lng: restaurantLng,
  );

  double? get distanceToCustomer => distanceTo(
    lat: customerLat,
    lng: customerLng,
  );

  String formatDistance(double? meters) {
    if (meters == null) {
      return 'Location missing';
    }

    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} meters';
    }

    final km = meters / 1000;

    return '${km.toStringAsFixed(2)} KM';
  }

  Future<void> openMap({
    required double? lat,
    required double? lng,
  }) async {
    if (lat == null || lng == null) {
      showMessage('Location not available');
      return;
    }

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> refreshOrder() async {
    final data = await OrderService.getOrderDetails(order['id']);

    if (!mounted) return;

    if (data != null) {
      setState(() {
        order = data;
      });
    }
  }

  Future<void> changeStatus(String status) async {
    setState(() {
      actionLoading = true;
    });

    final success = await OrderService.updateOrderStatus(
      orderId: order['id'],
      status: status,
    );

    if (!mounted) return;

    setState(() {
      actionLoading = false;
    });

    if (success) {
      showMessage('Order updated successfully');
      await refreshOrder();
    } else {
      showMessage('Failed to update order');
    }
  }

  String textValue(dynamic value) {
    if (value == null) return 'N/A';
    return value.toString();
  }

  Widget infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget orderInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            infoRow('Order No', '#${textValue(order['order_no'])}'),
            infoRow('Order Status', textValue(order['order_status'])),
            infoRow('Rider Status', textValue(order['rider_status'])),
            infoRow('Payment Status', textValue(order['payment_status'])),
            infoRow('Payment Method', textValue(order['payment_method'])),
            infoRow('Rider Fees', 'SAR ${textValue(order['delivery_fee'])}'),
            infoRow('Restaurant Distance', formatDistance(distanceToRestaurant)),
            infoRow('Customer Distance', formatDistance(distanceToCustomer)),
          ],
        ),
      ),
    );
  }

  Widget restaurantCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 26,
              backgroundColor: Colors.deepOrange,
              child: Icon(Icons.restaurant, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textValue(order['restaurant']?['name']),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    textValue(order['restaurant']?['address']),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Distance: ${formatDistance(distanceToRestaurant)}',
                    style: const TextStyle(
                      color: Colors.deepOrange,
                      fontWeight: FontWeight.bold,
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

  Widget itemsCard() {
    final items = order['items'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Items',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (items == null || items is! List || items.isEmpty)
              const Text('No items found')
            else
              Column(
                children: items.map<Widget>((item) {
                  final food = item['food_item'];
                  final image = food?['image'];

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: image == null
                          ? Container(
                        width: 52,
                        height: 52,
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.fastfood),
                      )
                          : Image.network(
                        image.toString(),
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return Container(
                            width: 52,
                            height: 52,
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.fastfood),
                          );
                        },
                      ),
                    ),
                    title: Text(textValue(food?['name'] ?? item['name'])),
                    subtitle: Text('Qty: ${textValue(item['quantity'])}'),
                    trailing: Text('SAR ${textValue(item['total'])}'),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget locationActionCard() {
    final showRestaurant =
        riderStatus == 'accepted' || riderStatus == 'assigned';

    final showCustomer =
        riderStatus == 'picked_up' || riderStatus == 'on_the_way';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delivery Flow',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            if (showRestaurant) ...[
              infoRow(
                'Pickup Location',
                hasRestaurantLocation
                    ? 'Restaurant location available'
                    : 'Restaurant location missing',
              ),
              infoRow('Distance', formatDistance(distanceToRestaurant)),
              ElevatedButton.icon(
                onPressed: hasRestaurantLocation
                    ? () => openMap(lat: restaurantLat, lng: restaurantLng)
                    : null,
                icon: const Icon(Icons.navigation),
                label: const Text('Open Restaurant Location'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed:
                actionLoading ? null : () => changeStatus('picked_up'),
                icon: const Icon(Icons.store),
                label: const Text('Picked Up'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],

            if (showCustomer) ...[
              infoRow(
                'Customer Location',
                hasCustomerLocation
                    ? 'Delivery location available'
                    : 'Customer location missing',
              ),
              infoRow('Distance', formatDistance(distanceToCustomer)),
              ElevatedButton.icon(
                onPressed: hasCustomerLocation
                    ? () => openMap(lat: customerLat, lng: customerLng)
                    : null,
                icon: const Icon(Icons.navigation),
                label: const Text('Open Customer Location'),
              ),
              const SizedBox(height: 10),
              if (riderStatus == 'picked_up')
                ElevatedButton.icon(
                  onPressed:
                  actionLoading ? null : () => changeStatus('on_the_way'),
                  icon: const Icon(Icons.delivery_dining),
                  label: const Text('Start Delivery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              if (riderStatus == 'on_the_way')
                ElevatedButton.icon(
                  onPressed:
                  actionLoading ? null : () => changeStatus('delivered'),
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Deliver Order'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
            ],

            if (riderStatus == 'delivered')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Order Delivered Successfully',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

            if (actionLoading) ...[
              const SizedBox(height: 12),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderNo = order['order_no'] ?? order['id'];

    return Scaffold(
      backgroundColor: const Color(0xffF7F4FA),
      appBar: AppBar(
        title: Text('Order #$orderNo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: refreshOrder,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshOrder,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            orderInfoCard(),
            const SizedBox(height: 12),
            restaurantCard(),
            const SizedBox(height: 12),
            itemsCard(),
            const SizedBox(height: 12),
            locationActionCard(),
          ],
        ),
      ),
    );
  }
}