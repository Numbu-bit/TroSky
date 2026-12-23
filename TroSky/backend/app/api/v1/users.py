"""Profile, notification preference, emergency contact, favourite, and
account security (password, email and phone change) endpoints."""

from __future__ import annotations

import uuid
from collections.abc import Sequence

from fastapi import APIRouter, Depends, File, UploadFile, status

from app.api.auth_dependencies import get_current_principal
from app.api.dependencies import (
    AuthServiceDep,
    CurrentPrincipal,
    MalwareScannerDep,
    StorageProviderDep,
    UserServiceDep,
)
from app.api.payment_dependencies import PaymentMethodServiceDep
from app.api.trip_dependencies import TripSearchServiceDep
from app.api.v1.views import avatar_url, payment_method_response
from app.core.config import get_settings
from app.core.ratelimit import rate_limit
from app.models.identity import NotificationPreference, User
from app.providers.storage.base import ObjectStorageProvider
from app.repositories.profile_repository import FavouriteRouteView
from app.schemas.common import MessageResponse
from app.schemas.notification import DeviceRegisterRequest, DeviceResponse
from app.schemas.payment import (
    PaymentMethodCreateRequest,
    PaymentMethodResponse,
    PaymentMethodUpdateRequest,
)
from app.schemas.user import (
    AccountDeletionRequest,
    ChangeEmailConfirmRequest,
    ChangeEmailRequest,
    ChangePasswordRequest,
    ChangePhoneConfirmRequest,
    ChangePhoneRequest,
    EmailChangeStartedResponse,
    EmergencyContactCreateRequest,
    EmergencyContactResponse,
    EmergencyContactUpdateRequest,
    FavouritePlaceCreateRequest,
    FavouritePlaceResponse,
    FavouritePlaceUpdateRequest,
    FavouriteRouteCreateRequest,
    FavouriteRouteResponse,
    NextTripResponse,
    NotificationPreferencesResponse,
    NotificationPreferencesUpdateRequest,
    PhoneChangeStartedResponse,
    UserProfileResponse,
    UserProfileUpdateRequest,
    UserResponse,
)
from app.services.trip_search_service import TripSearchService
from app.utilities.ghana_card import mask_card_number

router = APIRouter()


async def _user_response(
    user: User, roles: list[str], storage: ObjectStorageProvider
) -> UserResponse:
    profile = None
    if user.profile is not None:
        profile = UserProfileResponse(
            full_name=user.profile.full_name,
            date_of_birth=user.profile.date_of_birth,
            gender=user.profile.gender,
            preferred_language=user.profile.preferred_language,
            avatar_url=await avatar_url(user.profile, storage),
            ghana_card_number=mask_card_number(user.profile.ghana_card_number),
            ghana_card_verified=user.profile.ghana_card_verified_at is not None,
        )
    return UserResponse(
        id=user.id,
        phone_number=user.phone_number,
        email=user.email,
        is_active=user.is_active,
        phone_verified=user.phone_verified_at is not None,
        email_verified=user.email_verified_at is not None,
        roles=roles,
        created_at=user.created_at,
        profile=profile,
    )


@router.get("/me", response_model=UserResponse)
async def get_me(
    principal: CurrentPrincipal, users: UserServiceDep, storage: StorageProviderDep
) -> UserResponse:
    user, roles = await users.get_user_with_roles(principal.user_id)
    return await _user_response(user, roles, storage)


@router.patch("/me", response_model=UserResponse)
async def update_me(
    body: UserProfileUpdateRequest,
    principal: CurrentPrincipal,
    users: UserServiceDep,
    storage: StorageProviderDep,
) -> UserResponse:
    await users.update_profile(principal.user_id, body)
    user, roles = await users.get_user_with_roles(principal.user_id)
    return await _user_response(user, roles, storage)


@router.delete("/me", response_model=MessageResponse)
async def delete_me(
    body: AccountDeletionRequest, principal: CurrentPrincipal, users: UserServiceDep
) -> MessageResponse:
    """Soft-deletes the account (data-minimization/retention rules apply
    server-side; see docs/data-retention-notes.md, Phase 11). Every session
    ends and the account's phones get no more pushes. Emergency contacts,
    saved mobile money numbers and favourites are deleted at once, the
    profile photo within the hour.

    Refused with 409 ``ACCOUNT_HAS_BOOKINGS`` (``details.
    booking_references``) while a booking's trip isn't over or a refund is on
    its way, and 409 ``ACCOUNT_HAS_BALANCE`` while the wallet has money in it
    or a withdrawal is not paid out yet.

    A driver's account is refused with 409 ``DRIVER_HAS_BALANCE`` while their
    wallet has money in it or a withdrawal is not paid out yet, and 409
    ``DRIVER_ON_TRIP`` while a trip of theirs is under way, someone aboard
    hasn't got off, or they accepted a trip that hasn't run yet (``details.
    trip_ids``). The message says what to do. Otherwise the driver goes
    offline, trips put to them and not accepted are declined, their booking
    requests move to other vehicles, and their vehicle assignments end."""
    await users.delete_account(principal.user_id, body.password)
    return MessageResponse(message="Account deleted.")


def _preferences_response(pref: NotificationPreference) -> NotificationPreferencesResponse:
    return NotificationPreferencesResponse(
        push_enabled=pref.push_enabled,
        sms_enabled=pref.sms_enabled,
        email_enabled=pref.email_enabled,
        booking_updates_enabled=pref.booking_updates_enabled,
        payment_enabled=pref.payment_enabled,
        promotions_enabled=pref.promotional_opt_in,
        promotional_opt_in=pref.promotional_opt_in,
    )


@router.get("/me/notification-preferences", response_model=NotificationPreferencesResponse)
async def get_notification_preferences(
    principal: CurrentPrincipal, users: UserServiceDep
) -> NotificationPreferencesResponse:
    """Channels and topics. A notification goes out by push, SMS or email
    only when its channel and its topic are both on; safety and account
    notifications always do."""
    pref = await users.get_notification_preferences(principal.user_id)
    return _preferences_response(pref)


@router.patch("/me/notification-preferences", response_model=NotificationPreferencesResponse)
async def update_notification_preferences(
    body: NotificationPreferencesUpdateRequest, principal: CurrentPrincipal, users: UserServiceDep
) -> NotificationPreferencesResponse:
    """Send only what changes. `safety_enabled` and `account_enabled` accept
    only `true` (422 otherwise)."""
    pref = await users.update_notification_preferences(principal.user_id, body)
    return _preferences_response(pref)


# ---------------------------------------------------------------------------
# Changing the password and the email address
# ---------------------------------------------------------------------------
@router.post(
    "/me/change-password",
    response_model=MessageResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("account:change_password"))],
)
async def change_password(
    body: ChangePasswordRequest, principal: CurrentPrincipal, auth: AuthServiceDep
) -> MessageResponse:
    """Set a new password, proving the current one. 401 `INVALID_CREDENTIALS`
    when the current password is wrong; 409 `PASSWORD_UNCHANGED` when the new
    one is the same, or `PASSWORD_POLICY_VIOLATION` when it is too weak.
    Signs out every other session; this one stays signed in."""
    await auth.change_password(
        principal.user_id,
        session_id=principal.session_id,
        current_password=body.current_password,
        new_password=body.new_password,
    )
    return MessageResponse(message="Password changed. Your other devices were signed out.")


@router.post(
    "/me/change-email",
    response_model=EmailChangeStartedResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("account:change_email"))],
)
async def change_email(
    body: ChangeEmailRequest, principal: CurrentPrincipal, auth: AuthServiceDep
) -> EmailChangeStartedResponse:
    """Start changing the account's email: proves the current password, then
    emails a code to the new address. The current address stays in use
    until `POST /users/me/change-email/confirm`. Call again to resend.
    401 `INVALID_CREDENTIALS`; 409 `EMAIL_UNCHANGED` or
    `EMAIL_ALREADY_REGISTERED`; 422 `EMAIL_DOMAIN_NOT_ALLOWED`; 429 within
    the resend cooldown."""
    sent_to = await auth.start_email_change(
        principal.user_id, new_email=body.new_email, current_password=body.current_password
    )
    return EmailChangeStartedResponse(
        message=(
            "We sent a code to your new email address. Your current one stays until you confirm."
        ),
        otp_sent_to=sent_to,
        expires_in_seconds=get_settings().OTP_EXPIRATION_SECONDS,
    )


@router.post(
    "/me/change-email/confirm",
    response_model=UserResponse,
    dependencies=[
        Depends(get_current_principal),
        Depends(rate_limit("account:change_email_confirm")),
    ],
)
async def confirm_email_change(
    body: ChangeEmailConfirmRequest,
    principal: CurrentPrincipal,
    auth: AuthServiceDep,
    users: UserServiceDep,
    storage: StorageProviderDep,
) -> UserResponse:
    """Switch to the new address with the code sent there; it counts as
    verified. The old address gets an email saying so. Wrong, expired or
    used-up codes answer as `POST /auth/verify-otp` does."""
    await auth.confirm_email_change(principal.user_id, new_email=body.new_email, code=body.code)
    user, roles = await users.get_user_with_roles(principal.user_id)
    return await _user_response(user, roles, storage)


@router.post(
    "/me/change-phone",
    response_model=PhoneChangeStartedResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("account:change_phone"))],
)
async def change_phone(
    body: ChangePhoneRequest, principal: CurrentPrincipal, auth: AuthServiceDep
) -> PhoneChangeStartedResponse:
    """Start changing the account's phone number: proves the current
    password, then sends a code (`channel` says where: texted to the new
    number, or emailed to the account's address). The current number stays
    in use until `POST /users/me/change-phone/confirm`. Call again to
    resend. 401 `INVALID_CREDENTIALS`; 409 `PHONE_UNCHANGED`,
    `PHONE_ALREADY_REGISTERED` or `EMAIL_REQUIRED`; 422
    `INVALID_PHONE_NUMBER`; 429 within the resend cooldown."""
    channel, sent_to = await auth.start_phone_change(
        principal.user_id,
        new_phone_number=body.new_phone_number,
        current_password=body.current_password,
    )
    return PhoneChangeStartedResponse(
        message="We sent you a code. Your current number stays until you confirm.",
        channel=channel,
        otp_sent_to=sent_to,
        expires_in_seconds=get_settings().OTP_EXPIRATION_SECONDS,
    )


@router.post(
    "/me/change-phone/confirm",
    response_model=UserResponse,
    dependencies=[
        Depends(get_current_principal),
        Depends(rate_limit("account:change_phone_confirm")),
    ],
)
async def confirm_phone_change(
    body: ChangePhoneConfirmRequest,
    principal: CurrentPrincipal,
    auth: AuthServiceDep,
    users: UserServiceDep,
    storage: StorageProviderDep,
) -> UserResponse:
    """Switch to the new number with the code; the person signs in with it
    from then on, and stays signed in here. The old number gets a text
    saying so, and other devices are signed out. Wrong, expired or used-up
    codes answer as `POST /auth/verify-otp` does."""
    await auth.confirm_phone_change(
        principal.user_id,
        session_id=principal.session_id,
        new_phone_number=body.new_phone_number,
        code=body.code,
    )
    user, roles = await users.get_user_with_roles(principal.user_id)
    return await _user_response(user, roles, storage)


@router.get("/me/emergency-contacts", response_model=list[EmergencyContactResponse])
async def list_emergency_contacts(
    principal: CurrentPrincipal, users: UserServiceDep
) -> list[EmergencyContactResponse]:
    contacts = await users.list_emergency_contacts(principal.user_id)
    return [EmergencyContactResponse.model_validate(c) for c in contacts]


@router.post(
    "/me/emergency-contacts",
    response_model=EmergencyContactResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_emergency_contact(
    body: EmergencyContactCreateRequest, principal: CurrentPrincipal, users: UserServiceDep
) -> EmergencyContactResponse:
    contact = await users.create_emergency_contact(principal.user_id, body)
    return EmergencyContactResponse.model_validate(contact)


@router.patch("/me/emergency-contacts/{contact_id}", response_model=EmergencyContactResponse)
async def update_emergency_contact(
    contact_id: uuid.UUID,
    body: EmergencyContactUpdateRequest,
    principal: CurrentPrincipal,
    users: UserServiceDep,
) -> EmergencyContactResponse:
    contact = await users.update_emergency_contact(principal.user_id, contact_id, body)
    return EmergencyContactResponse.model_validate(contact)


@router.delete(
    "/me/emergency-contacts/{contact_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
)
async def delete_emergency_contact(
    contact_id: uuid.UUID, principal: CurrentPrincipal, users: UserServiceDep
) -> None:
    await users.delete_emergency_contact(principal.user_id, contact_id)


@router.post("/me/devices", response_model=DeviceResponse, status_code=status.HTTP_201_CREATED)
async def register_device(
    body: DeviceRegisterRequest, principal: CurrentPrincipal, users: UserServiceDep
) -> DeviceResponse:
    """Registers (or refreshes) this device's push token. Idempotent per
    ``(user, device_id)`` — calling it again just updates the token."""
    device = await users.register_device(
        principal.user_id,
        device_id=body.device_id,
        platform=body.platform,
        push_token=body.push_token,
    )
    return DeviceResponse.model_validate(device)


@router.post("/me/avatar", response_model=UserResponse)
async def upload_avatar(
    principal: CurrentPrincipal,
    users: UserServiceDep,
    storage: StorageProviderDep,
    scanner: MalwareScannerDep,
    file: UploadFile = File(..., description="A JPEG or PNG, up to 5 MB."),
) -> UserResponse:
    """Upload a profile photo, replacing any earlier one. ``avatar_url`` in
    the response is a signed link valid for an hour; ``GET /users/me``
    always returns a fresh one."""
    await users.set_avatar(
        principal.user_id,
        filename=file.filename or "avatar",
        content_type=file.content_type or "application/octet-stream",
        data=await file.read(),
        storage=storage,
        scanner=scanner,
    )
    user, roles = await users.get_user_with_roles(principal.user_id)
    return await _user_response(user, roles, storage)


async def _with_next_trips(
    favourites: Sequence[FavouriteRouteView], search: TripSearchService
) -> list[FavouriteRouteResponse]:
    upcoming = await search.next_departures(
        [(f.origin_stop_id, f.destination_stop_id) for f in favourites]
    )
    responses = []
    for favourite in favourites:
        departure = upcoming.get((favourite.origin_stop_id, favourite.destination_stop_id))
        next_trip = None
        if departure is not None:
            next_trip = NextTripResponse(
                trip_id=departure.trip_id,
                scheduled_departure_at=departure.scheduled_departure_at,
                available_seats=departure.available_seats,
                fare=departure.fare.current,
                currency=departure.fare.currency,
            )
        responses.append(
            FavouriteRouteResponse.model_validate(favourite).model_copy(
                update={"next_trip": next_trip}
            )
        )
    return responses


@router.get("/me/favourite-routes", response_model=list[FavouriteRouteResponse])
async def list_favourite_routes(
    principal: CurrentPrincipal, users: UserServiceDep, search: TripSearchServiceDep
) -> list[FavouriteRouteResponse]:
    """Journeys pinned to the Home screen, oldest first."""
    favourites = await users.list_favourite_routes(principal.user_id)
    return await _with_next_trips(favourites, search)


@router.post(
    "/me/favourite-routes",
    response_model=FavouriteRouteResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_favourite_route(
    body: FavouriteRouteCreateRequest,
    principal: CurrentPrincipal,
    users: UserServiceDep,
    search: TripSearchServiceDep,
) -> FavouriteRouteResponse:
    """Pin a journey (board at one stop, get off at another). 409 if it is
    already pinned, or the limit is reached."""
    favourite = await users.add_favourite_route(
        principal.user_id,
        origin_stop_id=body.origin_stop_id,
        destination_stop_id=body.destination_stop_id,
        label=body.label,
    )
    return (await _with_next_trips([favourite], search))[0]


@router.delete(
    "/me/favourite-routes/{favourite_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
)
async def delete_favourite_route(
    favourite_id: uuid.UUID, principal: CurrentPrincipal, users: UserServiceDep
) -> None:
    await users.delete_favourite_route(principal.user_id, favourite_id)


# ---------------------------------------------------------------------------
# Favourite places (Home and Work shortcuts)
# ---------------------------------------------------------------------------
@router.get("/me/favourite-places", response_model=list[FavouritePlaceResponse])
async def list_favourite_places(
    principal: CurrentPrincipal, users: UserServiceDep
) -> list[FavouritePlaceResponse]:
    """Home first, then work, then other places, oldest first."""
    places = await users.list_favourite_places(principal.user_id)
    return [FavouritePlaceResponse.model_validate(place) for place in places]


@router.post(
    "/me/favourite-places",
    response_model=FavouritePlaceResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_favourite_place(
    body: FavouritePlaceCreateRequest, principal: CurrentPrincipal, users: UserServiceDep
) -> FavouritePlaceResponse:
    """Save a place: a stop, a point, or both. 409 `FAVOURITE_PLACE_EXISTS`
    for a second home or work (change it instead), `FAVOURITE_PLACES_LIMIT`
    at the limit; 404 for an unknown stop."""
    place = await users.add_favourite_place(principal.user_id, body)
    return FavouritePlaceResponse.model_validate(place)


@router.patch("/me/favourite-places/{place_id}", response_model=FavouritePlaceResponse)
async def update_favourite_place(
    place_id: uuid.UUID,
    body: FavouritePlaceUpdateRequest,
    principal: CurrentPrincipal,
    users: UserServiceDep,
) -> FavouritePlaceResponse:
    place = await users.update_favourite_place(principal.user_id, place_id, body)
    return FavouritePlaceResponse.model_validate(place)


@router.delete(
    "/me/favourite-places/{place_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
)
async def delete_favourite_place(
    place_id: uuid.UUID, principal: CurrentPrincipal, users: UserServiceDep
) -> None:
    await users.delete_favourite_place(principal.user_id, place_id)


# ---------------------------------------------------------------------------
# Saved payment methods
# ---------------------------------------------------------------------------
@router.get("/me/payment-methods", response_model=list[PaymentMethodResponse])
async def list_payment_methods(
    principal: CurrentPrincipal, methods: PaymentMethodServiceDep
) -> list[PaymentMethodResponse]:
    """Saved mobile money numbers, the default first. Numbers are masked;
    pay with one by sending its id as ``payment_method_id``."""
    return [payment_method_response(m) for m in await methods.list_methods(principal.user_id)]


@router.post(
    "/me/payment-methods",
    response_model=PaymentMethodResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_payment_method(
    body: PaymentMethodCreateRequest,
    principal: CurrentPrincipal,
    methods: PaymentMethodServiceDep,
) -> PaymentMethodResponse:
    method = await methods.add_method(
        principal.user_id,
        channel=body.channel,
        phone_number=body.phone_number,
        label=body.label,
        make_default=body.is_default,
    )
    return payment_method_response(method)


@router.patch("/me/payment-methods/{method_id}", response_model=PaymentMethodResponse)
async def update_payment_method(
    method_id: uuid.UUID,
    body: PaymentMethodUpdateRequest,
    principal: CurrentPrincipal,
    methods: PaymentMethodServiceDep,
) -> PaymentMethodResponse:
    """Rename a method, or make it the default."""
    method = await methods.update_method(
        principal.user_id,
        method_id,
        label=body.label,
        label_given="label" in body.model_fields_set,
        make_default=body.is_default is True,
    )
    return payment_method_response(method)


@router.delete(
    "/me/payment-methods/{method_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
)
async def delete_payment_method(
    method_id: uuid.UUID, principal: CurrentPrincipal, methods: PaymentMethodServiceDep
) -> None:
    """Forget a saved number. If it was the default, the newest remaining
    method becomes the default."""
    await methods.delete_method(principal.user_id, method_id)
