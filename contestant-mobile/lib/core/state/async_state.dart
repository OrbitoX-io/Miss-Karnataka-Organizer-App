import 'package:flutter/foundation.dart';
import '../errors/api_error.dart';

/// Explicit 8-state immutable view state union required for all features.
sealed class ViewState<T> {
  const ViewState();

  bool get isLoading => this is LoadingState<T>;
  bool get isSubmitting => this is SubmittingState<T>;

  T? get dataOrNull => switch (this) {
        LoadedState<T>(:final data) => data,
        SubmittingState<T>(:final data) => data,
        SuccessState<T>(:final data) => data,
        RecoverableErrorState<T>(:final previousData) => previousData,
        _ => null,
      };
}

@immutable
final class InitialState<T> extends ViewState<T> {
  const InitialState();
}

@immutable
final class LoadingState<T> extends ViewState<T> {
  const LoadingState({this.message});
  final String? message;
}

@immutable
final class LoadedState<T> extends ViewState<T> {
  const LoadedState(this.data);
  final T data;
}

@immutable
final class EmptyState<T> extends ViewState<T> {
  const EmptyState({required this.title, required this.message});
  final String title;
  final String message;
}

@immutable
final class SubmittingState<T> extends ViewState<T> {
  const SubmittingState({this.data, this.message});
  final T? data;
  final String? message;
}

@immutable
final class SuccessState<T> extends ViewState<T> {
  const SuccessState(this.data, {this.message});
  final T data;
  final String? message;
}

@immutable
final class RecoverableErrorState<T> extends ViewState<T> {
  const RecoverableErrorState(this.error, {this.previousData});
  final ApiError error;
  final T? previousData;
}

@immutable
final class FatalErrorState<T> extends ViewState<T> {
  const FatalErrorState(this.error);
  final ApiError error;
}
