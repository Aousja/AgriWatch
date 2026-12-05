// Shared versioned contract for a protected web workspace. No service key here.
// Caller passes its existing authenticated Supabase client (native or Firebase).
export function authorityApi(client) {
  const call = async (name, args) => {
    const { data, error } = await client.rpc(name, args);
    if (error) throw new Error('Organization operation unavailable or unauthorized.');
    return data;
  };
  return {
    workspace: () => call('aw_workspace_v1'),
    directory: () => call('aw_admin_directory_v1'),
    cases: memberId => call('aw_cases_v1', { member_id: memberId }),
    notifications: memberId => call('aw_notifications_v1', { member_id: memberId }),
    destinations: (caseId, memberId, action) => call('aw_case_destinations_v1', {
      case_id: caseId, member_id: memberId, action,
    }),
    act: ({ caseId, memberId, revision, action, message, requestId, destination = null }) =>
      call('aw_case_action_v1', { case_id: caseId, member_id: memberId,
        expected_revision: revision, action, message, request_id: requestId, destination }),
    tracking: caseId => call('aw_report_tracking_v1', { case_id: caseId }),
    reviewMembership: ({ requestRef, organization, jurisdiction, designation, capabilities, action, reason }) =>
      call('aw_review_membership_v1', { request_ref: requestRef, organization, jurisdiction,
        designation, capabilities, review_action: action, reason }),
  };
}
