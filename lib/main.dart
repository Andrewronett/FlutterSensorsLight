import 'dart:async';
import 'package:flutter/material.dart';
import 'package:light/light.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sensor de Luz Ambiental',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        useMaterial3: true,
      ),
      home: const LightSensorPage(),
    );
  }
}

class LightSensorPage extends StatefulWidget {
  const LightSensorPage({super.key});

  @override
  State<LightSensorPage> createState() => _LightSensorPageState();
}

class _LightSensorPageState extends State<LightSensorPage> {
  Light? _light;
  StreamSubscription<int>? _subscription;
  int _luxValue = 0;

  @override
  void initState() {
    super.initState();
    _light = Light();
    _startListening();
  }

  void _startListening() {
    try {
      _subscription = _light!.lightSensorStream.listen((luxValue) {
        setState(() {
          _luxValue = luxValue;
        });
      });
    } catch (e) {
      debugPrint('Error al inicializar el sensor de luz: $e');
    }
  }

  void _stopListening() {
    _subscription?.cancel();
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Escala visual del valor de luz
    double intensity = (_luxValue / 1000).clamp(0.0, 1.0);

    Color color;
    if (_luxValue < 100) {
      color = Colors.blue;
    } else if (_luxValue < 500) {
      color = Colors.amber;
    } else {
      color = Colors.green;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sensor de Luz Ambiental'),
        backgroundColor: Colors.amber,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.light_mode, size: 80, color: Colors.amber),
              const SizedBox(height: 20),
              Text(
                'Intensidad de luz:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Text(
                '$_luxValue lux',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                height: 25,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: intensity,
                  child: Container(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _luxValue < 100
                    ? 'Ambiente oscuro'
                    : _luxValue < 500
                        ? 'Luz media'
                        : 'Ambiente brillante',
                style: TextStyle(
                  fontSize: 18,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
