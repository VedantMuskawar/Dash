import 'package:core_bloc/core_bloc.dart';
import 'package:dash_mobile/presentation/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  Bloc.observer = const AppBlocObserver();
  runApp(const DashMobileApp());
}
