import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/trip.dart';
import '../providers/auth_provider.dart';

class TripDetailScreen extends StatelessWidget {
  final Trip trip;

  const TripDetailScreen({
    super.key,
    required this.trip,
  });

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final priceText = trip.price != null
        ? '\$${trip.price!.toStringAsFixed(trip.price! % 1 == 0 ? 0 : 2)}'
        : 'Price on request';

    final descriptionText = (trip.description != null &&
            trip.description!.trim().isNotEmpty)
        ? trip.description!.trim()
        : 'Explore ${trip.destination} with ${trip.title}. '
            'This package includes curated local highlights, comfortable '
            'accommodations, and flexible itinerary options tailored for an '
            'unforgettable getaway.';

    return Scaffold(
      appBar: AppBar(
        title: Text(trip.title.isNotEmpty ? trip.title : 'Trip Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          trip.destination.isNotEmpty
                              ? trip.destination
                              : 'Destination TBD',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    trip.title.isNotEmpty ? trip.title : 'Untitled Trip',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Chip(
                    label: Text(
                      priceText,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (trip.startDate != null || trip.endDate != null) ...[
              Text(
                'Schedule',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    [
                      if (trip.startDate != null)
                        'Start: ${_formatDate(trip.startDate!)}',
                      if (trip.endDate != null)
                        'End: ${_formatDate(trip.endDate!)}',
                    ].join('  •  '),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],

            Text(
              'About This Trip',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              descriptionText,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 32),

            if (!isAdmin)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Booking request sent for ${trip.title}!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.flight_takeoff),
                  label: const Text('Book This Trip'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}