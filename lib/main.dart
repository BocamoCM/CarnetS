import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'picker/picker.dart';

const navy = Color(0xFF19234A);
const red = Color(0xFFC81E28);
const yellow = Color(0xFFF5C81E);

// ---- Datos del carnet (cámbialos aquí) ----
const nombre = 'BORJA';
const apellido1 = 'CARRERES';
const apellido2 = 'MOMPÓ';
const sexo = 'M';
const nacionalidad = 'ESP';
const edad = '20';
const motivo = 'SUBNORMAL';
const validez = 'PARA SIEMPRE';
const numeroMiembro = '3301-0815-4899';

void main() => runApp(const CarnetApp());

class CarnetApp extends StatelessWidget {
  const CarnetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carnet de Subnormal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: navy,
        brightness: Brightness.dark,
      ),
      home: const CarnetPage(),
    );
  }
}

class CarnetPage extends StatefulWidget {
  const CarnetPage({super.key});

  @override
  State<CarnetPage> createState() => _CarnetPageState();
}

class _CarnetPageState extends State<CarnetPage> {
  static const _prefKey = 'foto_carnet';
  Uint8List? _foto;

  @override
  void initState() {
    super.initState();
    _cargarFoto();
  }

  Future<void> _cargarFoto() async {
    final prefs = await SharedPreferences.getInstance();
    final b64 = prefs.getString(_prefKey);
    if (b64 != null) {
      try {
        setState(() => _foto = base64Decode(b64));
      } catch (_) {
        await prefs.remove(_prefKey);
      }
    }
  }

  Future<void> _elegirFoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 700,
      maxHeight: 1000,
      imageQuality: 85,
    );
    if (picked == null) return;

    await _guardarFoto(await picked.readAsBytes());
  }

  /// Reduce la foto (para que quepa en el almacenamiento del navegador)
  /// y la guarda dentro de la app. Funciona en Android, iOS y web.
  Future<void> _guardarFoto(Uint8List original) async {
    final bytes = await _reducir(original);
    setState(() => _foto = bytes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, base64Encode(bytes));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('La foto se ve, pero no se ha podido guardar para la próxima vez.'),
      ));
    }
  }

  Future<Uint8List> _reducir(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 600);
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List() ?? bytes;
    } catch (_) {
      return bytes;
    }
  }

  Future<void> _quitarFoto() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
    setState(() => _foto = null);
  }

  void _menuFoto() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Elegir de la galería'),
              onTap: () {
                Navigator.pop(ctx);
                _elegirFoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Hacer foto'),
              onTap: () {
                Navigator.pop(ctx);
                _elegirFoto(ImageSource.camera);
              },
            ),
            if (_foto != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Quitar foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  _quitarFoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _botonFoto() {
    final boton = FilledButton.icon(
      onPressed: kIsWeb ? () {} : _menuFoto,
      icon: const Icon(Icons.add_a_photo),
      label: Text(_foto == null ? 'Subir mi foto' : 'Cambiar foto'),
    );
    if (!kIsWeb) return boton;
    // En web, el toque lo recibe un <input type="file"> invisible encima del botón
    return Stack(
      children: [
        IgnorePointer(child: boton),
        Positioned.fill(child: webFilePicker(onPicked: _guardarFoto)),
      ],
    );
  }

  void _ensenar() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PantallaCompleta(foto: _foto)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi carnet'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Carnet(
                foto: _foto,
                onFotoTap: kIsWeb ? null : _menuFoto,
                fotoTapTarget: kIsWeb ? webFilePicker(onPicked: _guardarFoto) : null,
              ),
              const SizedBox(height: 28),
              _botonFoto(),
              if (kIsWeb && _foto != null)
                TextButton.icon(
                  onPressed: _quitarFoto,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Quitar foto'),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _ensenar,
                icon: const Icon(Icons.fullscreen),
                label: const Text('Enseñar carnet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pantalla completa en horizontal, para enseñarlo "como un DNI".
class PantallaCompleta extends StatefulWidget {
  const PantallaCompleta({super.key, this.foto});
  final Uint8List? foto;

  @override
  State<PantallaCompleta> createState() => _PantallaCompletaState();
}

class _PantallaCompletaState extends State<PantallaCompleta> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Carnet(foto: widget.foto),
          ),
        ),
      ),
    );
  }
}

/// El carnet, dibujado en milímetros reales (85,6 × 54 mm) y escalado.
class Carnet extends StatefulWidget {
  const Carnet({super.key, this.foto, this.onFotoTap, this.fotoTapTarget});
  final Uint8List? foto;
  final VoidCallback? onFotoTap;
  final Widget? fotoTapTarget;

  @override
  State<Carnet> createState() => _CarnetState();
}

class _CarnetState extends State<Carnet> with SingleTickerProviderStateMixin {
  late final AnimationController _brillo = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _brillo.dispose();
    super.dispose();
  }

  static const _grises = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 85.6 / 54,
      child: LayoutBuilder(builder: (context, c) {
        final mm = c.maxWidth / 85.6;

        Text t(String s, double size, {Color color = navy, bool mono = false}) {
          return Text(
            s,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: size * mm,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1.0,
              fontFamily: mono ? 'monospace' : null,
              fontFamilyFallback: mono ? const ['Courier', 'Menlo'] : null,
            ),
          );
        }

        Widget pos(double x, double y, Widget w) =>
            Positioned(left: x * mm, top: y * mm, child: w);

        Widget campo(double x, double y, String label, List<String> valores,
            {double size = 3.2, bool mono = false}) {
          return pos(
            x,
            y,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                t(label, 1.75),
                SizedBox(height: 0.5 * mm),
                for (final v in valores) ...[
                  t(v, size, mono: mono),
                  SizedBox(height: 0.3 * mm),
                ],
              ],
            ),
          );
        }

        final foto = widget.foto;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3.18 * mm),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEEF3FC), Color(0xFFDDE7FA)],
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x88000000), blurRadius: 30, offset: Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3.18 * mm),
            child: Stack(
              children: [
                // Bandera
                Positioned(
                  left: 3.5 * mm,
                  top: 3 * mm,
                  width: 10 * mm,
                  height: 6.6 * mm,
                  child: const Column(children: [
                    Expanded(flex: 1, child: ColoredBox(color: red, child: SizedBox.expand())),
                    Expanded(flex: 2, child: ColoredBox(color: yellow, child: SizedBox.expand())),
                    Expanded(flex: 1, child: ColoredBox(color: red, child: SizedBox.expand())),
                  ]),
                ),
                // Título y subtítulo
                Positioned(
                  left: 15.5 * mm,
                  top: 3.2 * mm,
                  width: 66.5 * mm,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: t('CARNET OFICIAL DE SUBNORMAL', 4.4),
                  ),
                ),
                pos(15.6, 7.9, t('REINO DEL SUBNORMAL', 2.6, color: red)),

                // Foto
                Positioned(
                  left: 3.5 * mm,
                  top: 12.5 * mm,
                  width: 23 * mm,
                  height: 34 * mm,
                  child: GestureDetector(
                    onTap: widget.onFotoTap,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x66FFFFFF),
                        border: Border.all(color: navy, width: 0.6 * mm),
                        borderRadius: BorderRadius.circular(1.2 * mm),
                      ),
                      child: Stack(fit: StackFit.expand, children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(0.6 * mm),
                        child: foto == null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add_a_photo, color: navy, size: 5 * mm),
                                    SizedBox(height: 1 * mm),
                                    t('FOTO', 2.2),
                                  ],
                                ),
                              )
                            : ColorFiltered(
                                colorFilter: _grises,
                                child: Image.memory(
                                  foto,
                                  gaplessPlayback: true,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              ),
                      ),
                      if (widget.fotoTapTarget != null) widget.fotoTapTarget!,
                      ]),
                    ),
                  ),
                ),

                // Foto fantasma pequeña (como la del DNI)
                if (foto != null)
                  Positioned(
                    left: 56 * mm,
                    top: 20.5 * mm,
                    width: 7 * mm,
                    height: 9.5 * mm,
                    child: Opacity(
                      opacity: 0.22,
                      child: ColorFiltered(
                        colorFilter: _grises,
                        child: Image.memory(foto, fit: BoxFit.cover, gaplessPlayback: true),
                      ),
                    ),
                  ),

                // Número y pastilla
                campo(30, 13, 'Nº DE MIEMBRO', [numeroMiembro], size: 3.6, mono: true),
                Positioned(
                  left: 65.5 * mm,
                  top: 12.6 * mm,
                  width: 16.6 * mm,
                  height: 5 * mm,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: navy, width: 0.45 * mm),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: t('MIEMBRO', 2.2),
                  ),
                ),

                // Campos
                campo(30, 21, 'APELLIDOS', [apellido1, apellido2]),
                campo(30, 31.4, 'NOMBRE', [nombre]),
                campo(30, 37.8, 'SEXO', [sexo]),
                campo(39, 37.8, 'NACIONALIDAD', [nacionalidad]),
                campo(58, 37.8, 'EDAD', [edad]),
                campo(30, 44, 'MOTIVO', [motivo]),
                campo(58, 44, 'VALIDEZ', [validez], size: 2.7),

                // Sello
                Positioned(
                  left: 66.7 * mm,
                  top: 23.2 * mm,
                  width: 13.6 * mm,
                  height: 13.6 * mm,
                  child: Transform.rotate(
                    angle: -22 * math.pi / 180,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: red, width: 0.5 * mm),
                      ),
                      child: Container(
                        width: 11 * mm,
                        height: 11 * mm,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: red, width: 0.35 * mm),
                        ),
                        child: t('APROBADO', 1.85, color: red),
                      ),
                    ),
                  ),
                ),

                // Pie
                Positioned(
                  left: 3.5 * mm,
                  top: 50 * mm,
                  width: 78.6 * mm,
                  height: 0.45 * mm,
                  child: const ColoredBox(color: navy),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 51 * mm,
                  child: Center(child: t('VÁLIDO EN TODO EL REINO DEL SUBNORMAL', 1.9)),
                ),

                // Brillo holográfico
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _brillo,
                      builder: (_, __) {
                        final s = _brillo.value * 1.8 - 0.4;
                        double k(double v) => v.clamp(0.0, 1.0);
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: const [
                                Color(0x00FFFFFF),
                                Color(0x22FF80FF),
                                Color(0x55FFFFFF),
                                Color(0x2280FFFF),
                                Color(0x00FFFFFF),
                              ],
                              stops: [k(s - 0.18), k(s - 0.07), k(s), k(s + 0.07), k(s + 0.18)],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
