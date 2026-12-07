# Formal Specification: Appointment Booking

## 1. Requirement Selected

This formal specification focuses on **FR-A01: Schedule a linked appointment** from CarePath's Appointment Management specification.

The specific behavior formalized is:

> A referral may have at most one active appointment, and a new booking must be rejected if the referral already has an active appointment or an unresolved booking attempt.

The model is written in **Z notation** and saved in `appointment_booking.zed`.

## 2. Formal Model

The model defines three state variables:

- `appointments`: Maps appointment identifiers to referral identifiers.
- `status`: Maps appointment identifiers to their current statuses.
- `unresolved`: Contains referrals with unresolved booking attempts.

The state invariant ensures that two Scheduled appointments cannot belong to the same referral unless they have the same appointment identifier.

The model includes the following schemas:

- `BookingState`: Defines the system state and its invariant.
- `InitBookingState`: Initializes an empty booking state.
- `BookAppointment`: Creates a Scheduled appointment when the booking conditions are satisfied.
- `BookAppointmentFailure`: Rejects an invalid booking without changing the state.
- `BookAppointmentTotal`: Combines successful and failed booking behavior.

## 3. Assumptions

The following assumptions were needed to formalize the requirement:

1. Only appointments with status `Scheduled` are considered active.
2. Canceled, Completed, and No-show appointments are not active.
3. Multiple historical appointments may reference the same referral.
4. Appointment identifiers are unique.
5. A rejected booking attempt does not change existing confirmed appointments.
6. For execution in Jaza, appointment and referral identifiers are represented using finite integer ranges.
7. External scheduling confirmation, authorization, patient relationships, and slot availability are outside the scope of this small model.

## 4. AI-Generated Specification and Corrections

AI was used to generate the initial Z specification.

The generated model correctly identified the relationship between appointments and referrals and the need to prevent duplicate active appointments.

However, several issues required correction during testing:

- A quantified expression caused a Jaza syntax error (`expected L_INREL`).
- The total operation schema initially produced a syntax error (`expected L_END_ZED`).
- Jaza could not enumerate the abstract appointment set, so finite integer ranges were introduced for execution.
- Interactive testing required valid Z values for state variables and operation inputs.

These corrections allowed the specification to load and execute in Jaza.

## 5. Testing

The model was tested using Jaza.

The following scenarios were exercised:

| Scenario | Observed result |
|---|---|
| Initialize the booking state | Empty appointment, status, and unresolved collections |
| Book the first appointment | Appointment successfully created |
| Book another appointment for a different referral | Second appointment successfully created |
| Attempt another booking for an already reserved referral | Rejected without modifying existing appointments |

The model loaded successfully after the syntax corrections.

## 6. Findings and Specification Updates

Formalization revealed several details that were not explicitly defined in the original natural-language specification.

The meaning of an active appointment was clarified to include only appointments with status `Scheduled`.

The specification was also updated to clarify that historical appointments may remain linked to their referrals, appointment identifiers must be unique, and rejected booking attempts must not modify existing confirmed appointment records.

These changes were added to the Domain Model section of `spec.md`.

## 7. Scope and Limitations

This model focuses on appointment-to-referral relationships and preventing duplicate active appointments.

It does not formally verify every part of FR-A01, including authorization, accepted referral status, external scheduling confirmation, slot availability, or correct patient association.

The model was executed against selected examples using Jaza, but exhaustive verification was not performed.