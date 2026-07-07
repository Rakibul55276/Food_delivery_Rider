import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/order_service.dart';
import 'login_screen.dart';
import 'order_details_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool loading = true;
  bool isActive = false;
  bool actionLoading = false;
  List<dynamic> orders = [];

  @override
  void initState() {
    super.initState();

    NotificationService.onNewOrderReceived = (RemoteMessage message) {
      showNewOrderPopup(message);
      loadOrders();
    };

    loadInitialData();
  }

  @override
  void dispose() {
    NotificationService.onNewOrderReceived = null;
    super.dispose();
  }

  Future<void> loadInitialData() async {
    setState(() {
      loading = true;
    });

    final status = await AuthService.getAvailability();
    final data = await OrderService.getOrders();

    if (!mounted) return;

    setState(() {
      isActive = status ?? false;
      orders = data;
      loading = false;
    });
  }

  Future<void> loadOrders() async {
    final data = await OrderService.getOrders();

    if (!mounted) return;

    setState(() {
      orders = data;
      loading = false;
    });
  }

  Future<void> loadAvailability() async {
    final status = await AuthService.getAvailability();

    if (!mounted) return;

    setState(() {
      isActive = status ?? false;
    });
  }

  void showNewOrderPopup(RemoteMessage message) {
    if (!mounted) return;

    final title = message.notification?.title ?? 'New Order Available';
    final body =
        message.notification?.body ?? 'A new delivery order is available';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: Colors.deepOrange.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delivery_dining,
                    size: 48,
                    color: Colors.deepOrange,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      loadOrders();
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('View Order'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> acceptOrder(int orderId) async {
    setState(() {
      actionLoading = true;
    });

    final success = await OrderService.acceptOrder(orderId);

    if (!mounted) return;

    setState(() {
      actionLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Order accepted successfully' : 'Failed to accept order',
        ),
      ),
    );

    if (success) {
      loadOrders();
    }
  }

  Future<void> declineOrder(int orderId) async {
    setState(() {
      actionLoading = true;
    });

    final success = await OrderService.declineOrder(orderId);

    if (!mounted) return;

    setState(() {
      actionLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Order declined' : 'Failed to decline order',
        ),
      ),
    );

    if (success) {
      loadOrders();
    }
  }

  Future<void> logout() async {
    await AuthService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  Future<void> toggleActive(bool value) async {
    final oldValue = isActive;

    setState(() {
      isActive = value;
    });

    final success = await AuthService.updateAvailability(value);

    if (!mounted) return;

    if (!success) {
      setState(() {
        isActive = oldValue;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update availability'),
        ),
      );

      return;
    }

    await loadAvailability();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'You are now active and available for orders'
              : 'You are now offline',
        ),
      ),
    );

    loadOrders();
  }

  void openProfile() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile screen will be added next'),
      ),
    );
  }

  Color statusColor(String? status) {
    switch (status) {
      case 'waiting_rider':
        return Colors.orange;
      case 'assigned':
        return Colors.blue;
      case 'accepted':
        return Colors.green;
      case 'picked_up':
        return Colors.purple;
      case 'on_the_way':
        return Colors.indigo;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String statusLabel(String? status) {
    switch (status) {
      case 'waiting_rider':
        return 'Waiting';
      case 'assigned':
        return 'Assigned';
      case 'accepted':
        return 'Accepted';
      case 'picked_up':
        return 'Picked Up';
      case 'on_the_way':
        return 'On The Way';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status ?? 'N/A';
    }
  }

  Widget waitingForOrders() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? Icons.delivery_dining : Icons.pause_circle,
              size: 80,
              color: isActive ? Colors.deepPurple : Colors.grey,
            ),
            const SizedBox(height: 30),
            Text(
              isActive ? 'Waiting for new orders...' : 'You are offline',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isActive
                  ? 'New available orders will appear here'
                  : 'Turn on Active to receive orders',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 26),
            ElevatedButton.icon(
              onPressed: loadInitialData,
              icon: const Icon(Icons.refresh),
              label: const Text('Check Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget orderCard(dynamic order) {
    final riderStatus = order['rider_status'];
    final orderStatus = order['order_status'];

    final canRespond =
        riderStatus == 'waiting_rider' || riderStatus == 'assigned';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderDetailsScreen(order: order),
                    ),
                  ).then((_) => loadInitialData());
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${order['order_no'] ?? 'Order'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Customer: ${order['user']?['name'] ?? 'N/A'}'),
                    Text(
                      'Restaurant: ${order['restaurant']?['name'] ?? 'N/A'}',
                    ),
                    Text('Total: SAR ${order['total_amount'] ?? '0.00'}'),
                  ],
                ),
              ),
            ),
            canRespond
                ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  onPressed: actionLoading
                      ? null
                      : () => acceptOrder(order['id']),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Accept'),
                ),
                const SizedBox(height: 6),
                ElevatedButton(
                  onPressed: actionLoading
                      ? null
                      : () => declineOrder(order['id']),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Decline'),
                ),
              ],
            )
                : Chip(
              label: Text(
                statusLabel(riderStatus ?? orderStatus),
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: statusColor(riderStatus ?? orderStatus),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7F4FA),
      appBar: AppBar(
        title: const Text('Rider Dashboard'),
        actions: [
          Row(
            children: [
              Text(
                isActive ? 'Active' : 'Offline',
                style: TextStyle(
                  color: isActive ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Switch(
                value: isActive,
                activeThumbColor: Colors.green,
                onChanged: toggleActive,
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: openProfile,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : orders.isEmpty
          ? waitingForOrders()
          : RefreshIndicator(
        onRefresh: loadInitialData,
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            return orderCard(orders[index]);
          },
        ),
      ),
    );
  }
}