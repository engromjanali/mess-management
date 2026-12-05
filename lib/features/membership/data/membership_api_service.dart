import 'package:mess_pilot/core/helpers/api_date.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:mess_pilot/config/util/app_constants.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/network/api_client.dart';
import 'package:mess_pilot/features/membership/domain/entities/mess_details_entity.dart';
import 'package:mess_pilot/features/membership/domain/entities/membership_status_entity.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MembershipApiService {
  const MembershipApiService(this._apiClient);

  final ApiClient _apiClient;
  static const String _membershipCacheKey = 'cached_membership_status';

  MembershipStatusEntity parseStatus(Map<String, dynamic> status) {
    return MembershipStatusEntity(
      current: status['current'] == null ? null : _membership(status['current'] as Map<String, dynamic>),
      memberships: (status['memberships'] as List<dynamic>? ?? []).map((item) => _membership(item as Map<String, dynamic>)).toList(),
      history: (status['history'] as List<dynamic>? ?? []).map((item) => _membership(item as Map<String, dynamic>)).toList(),
      pendingRequests: (status['pending_requests'] as List<dynamic>? ?? []).map((item) => _joinRequest(item as Map<String, dynamic>)).toList(),
      joinRequests: (status['join_requests'] as List<dynamic>? ?? []).map((item) => _joinRequest(item as Map<String, dynamic>)).toList(),
      invites: (status['invites'] as List<dynamic>? ?? []).map((item) {
        final json = item as Map<String, dynamic>;
        final status = json['status'] as String? ?? 'pending';
        return InviteSummaryEntity(
          id: json['id'] as int,
          messId: json['mess_id'] as int,
          messName: json['mess_name'] as String,
          messImageUrl: json['mess_image'] as String? ?? '',
          inviteCode: json['invite_code'] as String,
          status: status.isEmpty ? 'pending' : status,
          seasonName: json['season_name'] as String?,
          expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '')?.toLocal(),
        );
      }).toList(),
      availableMesses: const [],
    );
  }

  MembershipStatusEntity? getCachedStatus() {
    try {
      final jsonStr = getIt<SharedPreferences>().getString(_membershipCacheKey);
      if (jsonStr == null || jsonStr.isEmpty) return null;
      return parseStatus(jsonDecode(jsonStr) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCachedStatus() async {
    try {
      await getIt<SharedPreferences>().remove(_membershipCacheKey);
    } catch (_) {}
  }

  Future<MembershipStatusEntity> getStatus() async {
    final statusResponse = await _apiClient.get<Map<String, dynamic>>(AppConstants.membershipStatusEndpoint);
    final status = statusResponse.data!;
    try {
      await getIt<SharedPreferences>().setString(_membershipCacheKey, jsonEncode(status));
    } catch (_) {}
    return parseStatus(status);
  }

  Future<MessPageEntity> getAvailableMesses({required int page, required int limit, String search = ''}) async {
    final response = await _apiClient.get<dynamic>(AppConstants.availableMessesEndpoint, queryParameters: {'page': page, 'per_page': limit, if (search.trim().isNotEmpty) 'search': search.trim()});
    final body = response.data;
    final pagination = body is Map<String, dynamic> && body['data'] is Map<String, dynamic> ? body['data'] as Map<String, dynamic> : body;
    final data = pagination is Map<String, dynamic> ? pagination['data'] ?? pagination['results'] ?? <dynamic>[] : pagination;
    final items = data is List<dynamic> ? data : <dynamic>[];
    final meta = pagination is Map<String, dynamic> && pagination['meta'] is Map<String, dynamic>
        ? pagination['meta'] as Map<String, dynamic>
        : pagination is Map<String, dynamic>
        ? pagination
        : <String, dynamic>{};
    final messes = items.map((item) {
      final json = item as Map<String, dynamic>;
      return MessSummaryEntity(id: json['id'] as int, name: json['name'] as String, address: json['address'] as String? ?? '', imageUrl: json['image'] as String? ?? '');
    }).toList();
    final total = (meta['total'] as num?)?.toInt() ?? (meta['count'] as num?)?.toInt() ?? messes.length;
    return MessPageEntity(
      messes: messes,
      currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
      lastPage:
          (meta['last_page'] as num?)?.toInt() ??
          (meta['count'] != null
              ? (total + limit - 1) ~/ limit
              : messes.length < limit
              ? page
              : page + 1),
      total: total,
    );
  }

  Future<void> joinInvite(String code) async {
    await _apiClient.post<void>(AppConstants.joinInviteEndpoint, data: {'invite_code': code});
  }

  Future<void> requestJoin(int messId) async {
    await _apiClient.post<void>(AppConstants.joinRequestEndpoint, data: {'mess_id': messId});
  }

  Future<void> createMess({required String name, required String address, required String seasonName, Uint8List? imageBytes, String? imageName}) async {
    final data = {'name': name, 'address': address, 'season_name': seasonName};
    if (imageBytes == null) {
      await _apiClient.post<void>(AppConstants.createMessEndpoint, data: data);
      return;
    }
    await _apiClient.postMultipart<void>(
      AppConstants.createMessEndpoint,
      data: data,
      files: [MapEntry('image', MultipartFile.fromBytes(imageBytes, filename: imageName ?? 'mess.jpg'))],
    );
  }

  Future<Map<String, dynamic>> findMember(String query) async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.memberLookupEndpoint, queryParameters: {'query': query});
    return response.data!;
  }

  /// Invites [userId] to the running season [seasonId].
  Future<Map<String, dynamic>> createInvite(String userId, {required String seasonId}) async {
    final response = await _apiClient.post<Map<String, dynamic>>(AppConstants.createInviteEndpoint, data: {'user_id': userId, 'season_id': int.parse(seasonId)});
    return response.data!;
  }

  Future<List<Map<String, dynamic>>> getManagerInvites() async {
    final response = await _apiClient.get<List<dynamic>>(AppConstants.createInviteEndpoint);
    return (response.data ?? []).cast<Map<String, dynamic>>();
  }

  Future<void> revokeInvite(int inviteId) async {
    await _apiClient.delete<void>(AppConstants.createInviteEndpoint, data: {'invite_id': inviteId});
  }

  Future<List<Map<String, dynamic>>> getManagerRequests() async {
    final response = await _apiClient.get<List<dynamic>>(AppConstants.managerJoinRequestsEndpoint);
    return (response.data ?? []).cast<Map<String, dynamic>>();
  }

  /// Active members of the current season; with [includeDisabled] also the
  /// members a manager disabled (each has a `disabled` flag).
  Future<List<Map<String, dynamic>>> getManagerMembers({bool includeDisabled = false, bool includeLeft = false}) async {
    final response = await _apiClient.get<List<dynamic>>(AppConstants.managerMembersEndpoint, queryParameters: {if (includeDisabled) 'include_disabled': true, if (includeLeft) 'include_left': true});
    return (response.data ?? []).cast<Map<String, dynamic>>();
  }

  /// Creates a temporary member with just a [name] in the running season
  /// [seasonId] (the manager's current season when empty).
  Future<Map<String, dynamic>> createTemporaryMember(String name, {String? seasonId}) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      AppConstants.createTemporaryMemberEndpoint,
      data: {'name': name, if (seasonId != null) 'season_id': int.parse(seasonId)},
    );
    return response.data!;
  }

  /// The real (non-temporary) members of the mess across all seasons; each
  /// target lists the seasons it belongs to with their membership state.
  Future<List<Map<String, dynamic>>> getTransferTargets() async {
    final response = await _apiClient.get<List<dynamic>>(AppConstants.transferTargetsEndpoint);
    return (response.data ?? []).cast<Map<String, dynamic>>();
  }

  /// Moves every meal, deposit and cost of the temporary member across all
  /// seasons to the real member [targetUserId], removes the temporary member,
  /// and returns the backend's summary message.
  Future<String> transferRecords(int membershipId, String targetUserId) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '${AppConstants.managerMembersEndpoint}/$membershipId/transfer-records',
      data: {'target_user_id': int.parse(targetUserId)},
    );
    return response.data?['message'] as String? ?? '';
  }

  /// Turns a member off: they can't open the mess until enabled again.
  Future<void> disableMember(int membershipId) => _memberAction(membershipId, 'disable');

  Future<void> enableMember(int membershipId) => _memberAction(membershipId, 'enable');

  /// Primary manager only; replaces any current acting manager.
  Future<void> makeActingManager(int membershipId) => _memberAction(membershipId, 'acting-manager');

  /// Primary manager only.
  Future<void> removeActingManager(int membershipId) async {
    await _apiClient.delete<void>('${AppConstants.managerMembersEndpoint}/$membershipId/acting-manager');
  }

  /// Primary manager only: the member becomes the primary manager and the
  /// caller a regular member.
  Future<void> transferOwnership(int membershipId) => _memberAction(membershipId, 'transfer-ownership');

  /// Accepting adds the user to the running season [seasonId].
  Future<void> decideRequest(int requestId, {required bool accept, String? seasonId}) async {
    await _apiClient.post<void>(
      AppConstants.joinRequestDecisionEndpoint,
      data: {'request_id': requestId, 'decision': accept ? 'accepted' : 'rejected', if (accept && seasonId != null) 'season_id': int.parse(seasonId)},
    );
  }

  /// The signed-in user's current mess and its active season.
  Future<MessDetailsEntity> getMessDetails() async {
    final response = await _apiClient.get<Map<String, dynamic>>(AppConstants.messDetailsEndpoint, options: Options(extra: {'sensitive': true}));
    final json = response.data!;
    final season = json['season'] as Map<String, dynamic>;
    final stats = json['stats'] as Map<String, dynamic>;
    final permissions = json['permissions'] as Map<String, dynamic>? ?? const {};
    return MessDetailsEntity(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      imageUrl: json['image'] as String? ?? '',
      mapUrl: json['map_url'] as String? ?? '',
      latitude: _double(json['latitude']),
      longitude: _double(json['longitude']),
      season: MessSeasonInfoEntity(
        id: season['id'] as int,
        name: season['name'] as String? ?? '',
        startDate: parseApiDay(season['start_date'] as String),
        endDate: season['end_date'] == null ? null : parseApiDay(season['end_date'] as String),
      ),
      myRole: json['my_role'] as String? ?? 'member',
      joinedAt: DateTime.tryParse(json['joined_at'] as String? ?? '')?.toLocal(),
      isManager: json['is_manager'] as bool? ?? json['my_role'] == 'manager',
      isMember: json['is_member'] as bool? ?? true,
      isActingManager: json['is_acting_manager'] as bool? ?? json['my_role'] == 'acting_manager',
      manager: _person(json['manager']),
      actingManager: _person(json['acting_manager']),
      members: (json['members'] as List<dynamic>? ?? []).map((item) {
        final member = item as Map<String, dynamic>;
        return MessMemberEntity(
          membershipId: member['membership_id'] as int,
          userId: member['user_id'] as int,
          name: member['name'] as String? ?? '',
          photoUrl: member['photo'] as String? ?? member['photo_url'] as String?,
          role: member['role'] as String? ?? 'member',
          joinedAt: DateTime.parse(member['joined_at'] as String).toLocal(),
        );
      }).toList(),
      stats: MessStatsEntity(
        members: (stats['members'] as num?)?.toInt() ?? 0,
        totalMeals: (stats['total_meals'] as num?)?.toDouble() ?? 0,
        mealRate: (stats['meal_rate'] as num?)?.toDouble() ?? 0,
        totalCost: (stats['total_cost'] as num?)?.toDouble() ?? 0,
        totalDeposit: (stats['total_deposit'] as num?)?.toDouble() ?? 0,
        fundBalance: (stats['fund_balance'] as num?)?.toDouble() ?? 0,
      ),
      canEdit: permissions['can_edit'] as bool? ?? false,
      canTransfer: permissions['can_transfer'] as bool? ?? false,
      canLeave: permissions['can_leave'] as bool? ?? false,
    );
  }

  Future<void> updateMess({required String name, required String address, required String email, required String phone, double? latitude, double? longitude, Uint8List? imageBytes, String? imageName, bool removeImage = false}) async {
    final data = <String, dynamic>{'name': name, 'address': address, 'email': email, 'phone': phone, 'latitude': latitude?.toStringAsFixed(7), 'longitude': longitude?.toStringAsFixed(7)};
    if (imageBytes != null) {
      await _apiClient.patch<void>(
        AppConstants.messUpdateEndpoint,
        data: FormData.fromMap({...data, 'image': MultipartFile.fromBytes(imageBytes, filename: imageName ?? 'mess.jpg')}),
      );
      return;
    }
    if (removeImage) data['remove_image'] = true;
    await _apiClient.patch<void>(AppConstants.messUpdateEndpoint, data: data);
  }

  Future<List<Map<String, dynamic>>> searchMessLocations(String query) async {
    final response = await _apiClient.get<List<dynamic>>('${AppConstants.messDetailsEndpoint}/location-search', queryParameters: {'q': query});
    return (response.data ?? const []).cast<Map<String, dynamic>>();
  }

  Future<void> leaveMess() async {
    await _apiClient.post<void>(AppConstants.leaveMessEndpoint);
  }

  /// Makes the selected real membership or leader-only season context current.
  Future<void> switchMembership(MembershipSummaryEntity membership) => switchSeason(membershipId: membership.membershipId, messId: membership.messId, seasonId: membership.seasonId);

  Future<void> switchSeason({required int? membershipId, required int messId, required int seasonId}) async {
    await _apiClient.post<void>(AppConstants.switchMembershipEndpoint, data: {'membership_id': membershipId, 'mess_id': messId, 'season_id': seasonId});
  }

  Future<void> declineInvite(String code) async {
    await _apiClient.post<void>(AppConstants.declineInviteEndpoint, data: {'invite_code': code});
  }

  Future<void> cancelJoinRequest(int requestId) async {
    await _apiClient.delete<void>('${AppConstants.joinRequestEndpoint}/$requestId');
  }

  Future<void> _memberAction(int membershipId, String action) async {
    await _apiClient.post<void>('${AppConstants.managerMembersEndpoint}/$membershipId/$action');
  }

  MessPersonEntity? _person(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    return MessPersonEntity(
      userId: value['user_id'] as int,
      name: value['name'] as String? ?? '',
      email: value['email'] as String? ?? '',
      phone: value['phone'] as String? ?? '',
      photoUrl: value['photo'] as String? ?? value['photo_url'] as String?,
    );
  }

  double? _double(Object? value) => value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

  MembershipSummaryEntity _membership(Map<String, dynamic> json) => MembershipSummaryEntity(
    membershipId: json['membership_id'] as int?,
    seasonId: json['season_id'] as int,
    messId: json['mess_id'] as int,
    messName: json['mess_name'] as String,
    messImageUrl: json['mess_image'] as String? ?? '',
    seasonName: json['season_name'] as String,
    role: json['role'] as String? ?? 'member',
    status: json['status'] as String?,
    totalDeposit: (json['total_deposit'] as num?)?.toDouble() ?? 0,
    totalMeal: (json['total_meal'] as num?)?.toDouble() ?? 0,
    seasonStartDate: tryParseApiDay(json['season_start_date']),
    seasonEndDate: tryParseApiDay(json['season_end_date']),
    joinedAt: DateTime.tryParse(json['joined_at'] as String? ?? '')?.toLocal(),
    isCurrent: json['is_current'] as bool? ?? false,
    canSwitch: json['can_switch'] as bool? ?? false,
    isManager: json['is_manager'] as bool? ?? json['role'] == 'manager',
    isMember: json['is_member'] as bool? ?? true,
    isActingManager: json['is_acting_manager'] as bool? ?? json['role'] == 'acting_manager',
  );

  JoinRequestSummaryEntity _joinRequest(Map<String, dynamic> json) => JoinRequestSummaryEntity(
    id: json['id'] as int,
    messId: json['mess_id'] as int,
    messName: json['mess_name'] as String,
    messImageUrl: json['mess_image'] as String? ?? '',
    status: json['status'] as String? ?? 'pending',
    seasonName: json['season_name'] as String?,
    expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? '')?.toLocal(),
  );
}
