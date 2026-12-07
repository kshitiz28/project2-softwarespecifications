// FR-R05: This module models the first response to a missing-information request.
module ReferralResponse

// FR-R05: The selected recipient and the response sender are users.
sig User {}
// Domain Model: Every request belongs to one referral.
sig Referral {}
// Domain Model: Referral statuses are recorded; this operation must preserve them.
sig Status {}
// FR-R05: A request has one selected recipient and one linked referral.
sig Request {
  // FR-R05: "Only the selected recipient may respond."
  recipient: one User,
  // FR-R05: "CarePath links the response to the request and referral."
  referral: one Referral
}
// FR-R05 and AC-R05: Before and after snapshots record responses and referral status.
sig State {
  // Domain access rule: Users must be signed in.
  signedIn: set User,
  // Domain access rule: A user must have permission for the patient and action.
  permitted: User -> Request,
  // FR-R05: Record the sender of each response.
  sender: Request -> lone User,
  // FR-R05: Keep the response linked to its request and referral.
  responseReferral: Request -> lone Referral,
  // FR-R05: Record response time as an integer instant, not an interval.
  respondedAt: Request -> lone Int,
  // AC-R05: Responding must not automatically accept or complete the referral.
  status: Referral -> one Status
}
// FR-R05: Response data must be either wholly absent or wholly present and correctly linked.
pred wellFormed[s: State] {
  // FR-R05: The sender, referral link, and response time are saved together.
  all q: Request | (some q.(s.sender)) iff
    (one q.(s.responseReferral) and one q.(s.respondedAt))
  // FR-R05: No orphan response links or timestamps exist.
  all q: Request | no q.(s.sender) implies
    (no q.(s.responseReferral) and no q.(s.respondedAt))
  // FR-R05: A stored response refers to the request's own referral.
  all q: Request | some q.(s.sender) implies q.(s.responseReferral) = q.referral
}
// FR-R05: Check recipient identity and the Domain Model access rule.
pred authorized[s: State, q: Request, u: User] {
  // Domain Model: Signed-in users only.
  u in s.signedIn
  // Domain Model: Permission is required for this action.
  u->q in s.permitted
  // FR-R05: The selected recipient alone may respond.
  u = q.recipient
}
// AC-R05: Model one atomic first-response attempt; rejected attempts preserve all data.
pred respond[b, a: State, q: Request, u: User, now: Int] {
  // Modeling assumption: Start from a valid snapshot and an unanswered request.
  wellFormed[b] and no q.(b.sender)
  // FR-R05: A response action does not change sessions or permissions.
  a.signedIn = b.signedIn and a.permitted = b.permitted
  // AC-R05: A response does not change any referral's status.
  a.status = b.status
  // FR-R05: Save sender, original referral link and supplied server time if authorized.
  authorized[b,q,u] implies {
    // FR-R05: Add this sender and preserve every other request's sender.
    a.sender = b.sender + q->u
    // FR-R05: Add this referral link and preserve every other response link.
    a.responseReferral = b.responseReferral + q->q.referral
    // FR-R05: Add this time and preserve every other response time.
    a.respondedAt = b.respondedAt + q->now
  }
  // NFR-R01: An unauthorized request changes nothing.
  not authorized[b,q,u] implies {
    // NFR-R01: No sender is added on rejection.
    a.sender = b.sender
    // NFR-R01: No response link is added on rejection.
    a.responseReferral = b.responseReferral
    // NFR-R01: No response time is added on rejection.
    a.respondedAt = b.respondedAt
  }
}
// FR-R05: A response attempt must preserve response-link integrity.
assert PreservesIntegrity {
  // FR-R05: Check all first-response attempts in the configured finite scope.
  all b,a: State,q: Request,u: User,t: Int | respond[b,a,q,u,t] implies wellFormed[a]
}
// FR-R05: An authorized first response must be stored with the correct sender and link.
assert StoresAuthorizedResponse {
  // FR-R05: A valid recipient cannot be silently ignored by the model.
  all b,a: State,q: Request,u: User,t: Int |
    respond[b,a,q,u,t] and authorized[b,q,u] implies
      (q.(a.sender)=u and q.(a.responseReferral)=q.referral and q.(a.respondedAt)=t)
}
// FR-R05 and NFR-R01: Wrong recipients cannot create a response.
assert RejectsWrongRecipient {
  // FR-R05: This is an independent postcondition of the transition, not a global fact.
  all b,a: State,q: Request,u: User,t: Int |
    respond[b,a,q,u,t] and u != q.recipient implies
      (a.sender=b.sender and a.responseReferral=b.responseReferral and a.respondedAt=b.respondedAt)
}
// AC-R05: Responding cannot accept or complete any referral.
assert PreservesReferralStatus {
  // AC-R05: Check the full frame condition for referral statuses.
  all b,a: State,q: Request,u: User,t: Int | respond[b,a,q,u,t] implies a.status=b.status
}
// AC-R05: Non-vacuity example: an authorized recipient responds at integer instant 2.
pred AcceptedExample {
  // AC-R05: Require a real stored response, not an empty universe.
  some b,a: State,q: Request,u: User |
    respond[b,a,q,u,2] and authorized[b,q,u] and q.(a.sender)=u
}
// FR-R05: Rejection example isolates wrong recipient while sign-in and permission are valid.
pred WrongRecipientExample {
  // FR-R05: A distinct signed-in, permitted user is rejected without a response.
  some b,a: State,q: Request,u: User |
    respond[b,a,q,u,2] and u != q.recipient and u in b.signedIn and
      u->q in b.permitted and no q.(a.sender)
}
// AC-R05: Expect a satisfiable successful example with two snapshots and 4-bit integers.
run AcceptedExample for 4 but exactly 2 State, 4 Int expect 1
// FR-R05: Expect a satisfiable rejection example (the attempt exists, but creates no response).
run WrongRecipientExample for 4 but exactly 2 State, 4 Int expect 1
// FR-R05: Expect no counterexample to linked response integrity within this scope.
check PreservesIntegrity for 4 but exactly 2 State, 4 Int expect 0
// FR-R05: Expect no counterexample to recording an authorized first response.
check StoresAuthorizedResponse for 4 but exactly 2 State, 4 Int expect 0
// FR-R05: Expect no counterexample to rejecting the wrong recipient.
check RejectsWrongRecipient for 4 but exactly 2 State, 4 Int expect 0
// AC-R05: Expect no counterexample to referral status preservation.
check PreservesReferralStatus for 4 but exactly 2 State, 4 Int expect 0
