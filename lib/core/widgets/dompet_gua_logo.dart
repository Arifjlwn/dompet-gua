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
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.primary, c.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            size: 17,
            color: Color(0xFF090D16),
          ),
        ),
        const SizedBox(width: 9),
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