import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../constants/app_constants.dart';
import '../types/ai_module.dart';
import '../types/analysis_models.dart';

/// Independent service for persisting, filtering, sorting, and deleting
/// screening analysis records scoped to the current user.
class AnalysisHistoryService {
  AnalysisHistoryService({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  static const _storagePrefix = 'retinai_history_';

  String _userKey(String userId) => '$_storagePrefix$userId';

  Future<List<AnalysisResult>> loadHistory({
    required String userId,
    String backendBaseUrl = '',
  }) async {
    final base = backendBaseUrl.trim().replaceAll(RegExp(r'/$'), '');
    if (base.isNotEmpty) {
      try {
        final response = await _apiClient.get('$base/api/v1/analyses');
        final data = response.data;
        if (data is List) {
          final remote = data
              .whereType<Map<String, dynamic>>()
              .map(AnalysisResult.fromJson)
              .toList();
          await _saveLocalList(userId, remote);
          return remote;
        }
      } catch (_) {
        // Fall back to locally persisted history if remote is unreachable.
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey(userId));
    if (raw == null || raw.isEmpty) return [];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(AnalysisResult.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRecord({
    required String userId,
    required AnalysisResult record,
    String backendBaseUrl = '',
  }) async {
    final current = await loadHistory(userId: userId);
    final updated = [
      record,
      ...current.where((item) => item.id != record.id),
    ].take(AppConstants.maxLocalHistoryItems).toList();
    await _saveLocalList(userId, updated);

    final base = backendBaseUrl.trim().replaceAll(RegExp(r'/$'), '');
    if (base.isNotEmpty) {
      try {
        await _apiClient.postJson('$base/api/v1/analyses', body: record.toJson());
      } catch (_) {}
    }
  }

  Future<void> deleteRecord({
    required String userId,
    required String recordId,
    String backendBaseUrl = '',
  }) async {
    final current = await loadHistory(userId: userId);
    final updated = current.where((item) => item.id != recordId).toList();
    await _saveLocalList(userId, updated);

    final base = backendBaseUrl.trim().replaceAll(RegExp(r'/$'), '');
    if (base.isNotEmpty) {
      try {
        await _apiClient.delete('$base/api/v1/analyses/$recordId');
      } catch (_) {}
    }
  }

  Future<void> clearHistory({required String userId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey(userId));
  }

  List<AnalysisResult> filterAndSort(
    List<AnalysisResult> items, {
    AiModule? moduleFilter,
    bool newestFirst = true,
  }) {
    final filtered = moduleFilter == null
        ? List<AnalysisResult>.from(items)
        : items.where((item) => item.module == moduleFilter).toList();

    filtered.sort((a, b) => newestFirst
        ? b.analysedAt.compareTo(a.analysedAt)
        : a.analysedAt.compareTo(b.analysedAt));
    return filtered;
  }

  Future<void> _saveLocalList(
    String userId,
    List<AnalysisResult> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_userKey(userId), encoded);
  }
}
