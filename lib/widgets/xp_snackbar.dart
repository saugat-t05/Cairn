import 'package:cairn/services/xp_service.dart';
import 'package:flutter/material.dart';

/// Shows "+70 XP", or a level-up message, after XP is awarded.
void showXpResult(BuildContext context, XpResult result) {
  if (result.xpEarned <= 0) return;

  final text = result.leveledUp
      ? '+${result.xpEarned} XP. Level up! You are now level ${result.newLevel}.'
      : '+${result.xpEarned} XP';

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}