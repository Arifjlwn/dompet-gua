import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

class DompetGuaLogo extends StatelessWidget {
  const DompetGuaLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: c.primary.withValues(alpha: 0.45),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: c.primary.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/icon/app_icon.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
            children: [
              TextSpan(
                text: 'Dompet',
                style: TextStyle(color: c.textPrimary),
              ),
              TextSpan(
                text: 'Gua',
                style: TextStyle(color: c.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}