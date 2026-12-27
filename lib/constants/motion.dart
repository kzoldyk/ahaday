import 'package:flutter/widgets.dart';

const Curve kEaseOut = Cubic(0.23, 1.0, 0.32, 1.0);
const Curve kSheetCurve = Cubic(0.32, 0.72, 0.0, 1.0);
const double kPressScale = 0.97;

bool shouldReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);
