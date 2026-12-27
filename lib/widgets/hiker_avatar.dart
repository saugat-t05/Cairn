import 'package:cairn/model/hiker.dart';
import 'package:cairn/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Round avatar with the hiker's initials.
class HikerAvatar extends StatelessWidget {
  const HikerAvatar({super.key, required this.hiker, this.radius = 24});

  final Hiker hiker;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: forest,
      child: Text(
        hiker.initials,
        style: TextStyle(
          fontSize: radius * 0.66,
          fontWeight: FontWeight.w700,
          color: cream,
        ),
      ),
    );
  }
}
