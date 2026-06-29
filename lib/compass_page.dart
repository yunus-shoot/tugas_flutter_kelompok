import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

class CompassPage extends StatelessWidget {
  const CompassPage({super.key});

  String _directionLabel(double heading) {
    const directions = [
      'Utara',
      'Timur Laut',
      'Timur',
      'Tenggara',
      'Selatan',
      'Barat Daya',
      'Barat',
      'Barat Laut'
    ];
    final index = ((heading + 22.5) ~/ 45) % directions.length;
    return directions[index];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kompas'),
      ),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (context, snapshot) {
          final heading = snapshot.data?.heading;

          if (heading == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Sensor kompas tidak tersedia atau belum siap di perangkat ini.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final normalizedHeading = (heading + 360) % 360;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 260,
                          height: 260,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 3,
                            ),
                          ),
                        ),
                        const Positioned(
                          top: 18,
                          child: Text(
                            'N',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ),
                        const Positioned(
                          right: 28,
                          child: Text(
                            'E',
                            style: TextStyle(fontSize: 22),
                          ),
                        ),
                        const Positioned(
                          bottom: 22,
                          child: Text(
                            'S',
                            style: TextStyle(fontSize: 22),
                          ),
                        ),
                        const Positioned(
                          left: 28,
                          child: Text(
                            'W',
                            style: TextStyle(fontSize: 22),
                          ),
                        ),
                        Transform.rotate(
                          angle: -normalizedHeading * math.pi / 180,
                          child: const Icon(
                            Icons.navigation,
                            size: 110,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.explore),
                    title: const Text('Arah Saat Ini'),
                    subtitle: Text(_directionLabel(normalizedHeading)),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.rotate_right),
                    title: const Text('Derajat'),
                    subtitle: Text('${normalizedHeading.toStringAsFixed(0)}°'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
