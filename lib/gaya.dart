import 'package:flutter/material.dart';

/// Kartu timbul yang sedikit mengecil saat disentuh.
class Timbul extends StatefulWidget {
  const Timbul({super.key, required this.child});
  final Widget child;

  @override
  State<Timbul> createState() => _TimbulState();
}

class _TimbulState extends State<Timbul> {
  bool tekan = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => tekan = true),
      onPointerUp: (_) => setState(() => tekan = false),
      onPointerCancel: (_) => setState(() => tekan = false),
      child: AnimatedScale(
        scale: tekan ? 0.98 : 1,
        duration: const Duration(milliseconds: 90),
        child: Card(
          color: const Color(0xFFFFFCF4),
          elevation: tekan ? 2 : 7,
          shadowColor: const Color(0xFF5A3A1E),
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFC9AE82)),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Bulatan nomor absen.
class Nomor extends StatelessWidget {
  const Nomor(this.angka, {super.key});
  final int angka;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F5F8C), Color(0xFF0E2438)],
        ),
        boxShadow: [
          BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(1, 3)),
        ],
      ),
      child: Text('$angka',
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }
}
