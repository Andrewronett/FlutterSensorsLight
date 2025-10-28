import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sensores: Velocidad',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Velocidad (acelerometro)'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // Subscripcion del acelerometro (sin gravedad)
  StreamSubscription<UserAccelerometerEvent>? _userAccSub;

  // Estado
  double _speedMs = 0.0; // m/s actual (magnitud)
  double _maxSpeedMs = 0.0; // maxima alcanzada
  bool _isMoving = false;
  DateTime? _lastTs;

  // Parametros de filtro/umbral
  static const double _deadzone = 0.08; // m/s^2, ignora micro vibraciones
  static const double _moveAccThreshold = 0.20; // m/s^2 para "en movimiento"
  static const double _minSpeedToConsiderMoving = 0.10; // m/s
  static const double _dragPerSecond = 1.2; // resistencia (s^-1)
  static const double _maxDt = 0.1; // seg; evita saltos tras pausa

  @override
  void initState() {
    super.initState();
    _userAccSub = userAccelerometerEventStream().listen(_onUserAccel);
  }

  @override
  void dispose() {
    _userAccSub?.cancel();
    super.dispose();
  }

  void _onUserAccel(UserAccelerometerEvent e) {
    final now = DateTime.now();
    double dt = 0;
    if (_lastTs != null) {
      dt = now.difference(_lastTs!).inMicroseconds / 1e6;
      if (dt <= 0 || dt.isNaN || dt.isInfinite) {
        dt = 0;
      }
    }
    _lastTs = now;

    if (dt == 0) return; // primer evento o dt no valido
    dt = dt.clamp(0.0, _maxDt);

    // Magnitud de aceleracion sin gravedad
    final aMag = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);

    // Deadzone para reducir ruido; solo resta magnitud, manteniendo positiva
    final aEff = (aMag - _deadzone).clamp(0.0, double.infinity);

    // Integracion simple: v(t+dt) = v(t) + a * dt
    double v = _speedMs + aEff * dt;

    // Arrastre exponencial para limitar deriva: v *= e^{-k dt}
    final drag = math.exp(-_dragPerSecond * dt);
    v *= drag;

    // Evita negativas por redondeos
    if (v < 1e-3) v = 0.0;

    // Estado de movimiento: por aceleracion o por velocidad
    final moving =
        (aMag > _moveAccThreshold) || (v > _minSpeedToConsiderMoving);

    setState(() {
      _speedMs = v;
      if (_speedMs > _maxSpeedMs) _maxSpeedMs = _speedMs;
      _isMoving = moving;
    });
  }

  void _reset() {
    setState(() {
      _speedMs = 0;
      _maxSpeedMs = 0;
      _isMoving = false;
      _lastTs = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    final speedKmh = _speedMs * 3.6;
    final maxKmh = _maxSpeedMs * 3.6;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Reiniciar',
            onPressed: _reset,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Estado',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Chip(
                  avatar: Icon(
                    _isMoving ? Icons.directions_run : Icons.stop,
                    color: _isMoving ? Colors.white : Colors.black87,
                  ),
                  label: Text(_isMoving ? 'En movimiento' : 'Quieto'),
                  backgroundColor: _isMoving
                      ? Colors.green.shade600
                      : Colors.grey.shade300,
                  labelStyle: TextStyle(
                    color: _isMoving ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Velocidad actual',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${speedKmh.toStringAsFixed(2)} km/h',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_speedMs.toStringAsFixed(2)} m/s',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Velocidad maxima alcanzada',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${maxKmh.toStringAsFixed(2)} km/h',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Nota: la velocidad se estima integrando la aceleracion del dispositivo y puede ser inestable; para mejor precision usa GPS o fusion de sensores.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
