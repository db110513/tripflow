import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/trip.dart';
import '../providers/auth_provider.dart';
import '../providers/trip_provider.dart';
import '../services/trip_service.dart';
import 'trip_detail_screen.dart';

class TripsScreen extends StatefulWidget {
  final AuthProvider authProvider;
  final TripProvider tripProvider;

  const TripsScreen({
    super.key,
    required this.authProvider,
    required this.tripProvider,
  });

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  final TripService _tripService = TripService();

  List<Trip> _trips = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTrips();
    });
  }

  Future<void> _loadTrips() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final trips = await _tripService.getAllTrips(token: auth.token);
      if (!mounted) return;
      setState(() {
        _trips = trips;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showCreateTripDialog() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only admins can create trips.')),
      );
      return;
    }

    final titleController = TextEditingController();
    final destinationController = TextEditingController();
    final priceController = TextEditingController();
    final durationDaysController = TextEditingController();
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (!auth.isAdmin) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Only admins can create trips.')),
                );
                return;
              }
              if (auth.token == null || auth.token!.isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('Missing auth token. Please log in again.'),
                  ),
                );
                return;
              }

              final title = titleController.text.trim();
              final destination = destinationController.text.trim();
              final price = double.tryParse(priceController.text.trim());
              final durationDays = int.tryParse(durationDaysController.text.trim());

              if (title.isEmpty ||
                  destination.isEmpty ||
                  price == null ||
                  durationDays == null) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter title, destination, valid price, and duration in days.',
                    ),
                  ),
                );
                return;
              }

              setDialogState(() => isSaving = true);
              try {
                final created = await _tripService.createTrip(
                  token: auth.token!,
                  body: {
                    'title': title,
                    'destination': destination,
                    'price': price,
                    'durationDays': durationDays,
                  },
                );

                if (!mounted) return;
                setState(() {
                  _trips = [created, ..._trips];
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Trip created')),
                );
              } catch (e) {
                setDialogState(() => isSaving = false);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceFirst('Exception: ', '')),
                  ),
                );
              }
            }

            return AlertDialog(
              title: const Text('New Trip (Admin)'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: destinationController,
                      decoration: const InputDecoration(labelText: 'Destination'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Price'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: durationDaysController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Duration (days)'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : submit,
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    destinationController.dispose();
    priceController.dispose();
    durationDaysController.dispose();
  }

  Future<void> _deleteTrip(Trip trip) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAdmin) return;
    if (auth.token == null || auth.token!.isEmpty) return;
    if (trip.id.isEmpty) return;

    try {
      await _tripService.deleteTrip(token: auth.token!, tripId: trip.id);
      if (!mounted) return;
      setState(() {
        _trips.removeWhere((item) => item.id == trip.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trips'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadTrips,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () {
              auth.logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              tooltip: 'Create Trip',
              onPressed: _showCreateTripDialog,
              child: const Icon(Icons.add),
            )
          : null,
      body: _buildBody(isAdmin: isAdmin),
    );
  }

  Widget _buildBody({required bool isAdmin}) {
    if (_isLoading && _trips.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _trips.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadTrips,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_trips.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadTrips,
        child: ListView(
          children: [
            const SizedBox(height: 180),
            Center(
              child: Text(
                isAdmin
                    ? 'No trips found. Tap + to create one.'
                    : 'No trips available right now.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTrips,
      child: ListView.builder(
        itemCount: _trips.length,
        itemBuilder: (context, index) {
          final trip = _trips[index];
          final title = trip.title.isNotEmpty ? trip.title : 'Untitled Trip';
          final priceText = trip.price != null
              ? '\$${trip.price!.toStringAsFixed(trip.price! % 1 == 0 ? 0 : 2)}'
              : '';

          final subtitleParts = [
            if (trip.destination.isNotEmpty) trip.destination,
            if (priceText.isNotEmpty) priceText,
          ];

          return ListTile(
            title: Text(title),
            subtitle: subtitleParts.isNotEmpty
                ? Text(subtitleParts.join(' · '))
                : null,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TripDetailScreen(trip: trip),
                ),
              );
            },
            trailing: isAdmin
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteTrip(trip),
                  )
                : const Icon(Icons.chevron_right),
          );
        },
      ),
    );
  }
}