"""Application configuration.

All runtime configuration is sourced from environment variables (or a local
``.env`` file in development) via ``pydantic-settings``. Configuration is
validated eagerly at import time so the process fails fast — and loudly — if
critical production configuration is missing, rather than starting in a
broken or insecure state.
"""

from __future__ import annotations

import ipaddress
from decimal import Decimal
from enum import StrEnum
from functools import lru_cache
from typing import Annotated, Any, Literal

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

_INSECURE_DEFAULT_MARKERS = ("change-me", "dev-only", "changeme", "insecure")


class AppEnv(StrEnum):
    DEVELOPMENT = "development"
    STAGING = "staging"
    PRODUCTION = "production"
    TEST = "test"


class EmailProviderName(StrEnum):
    CONSOLE = "console"
    SMTP = "smtp"
    SANDBOX = "sandbox"
    SES = "ses"
    # HTTPS APIs: for hosts that block SMTP ports (Render's free plan).
    BREVO = "brevo"
    RESEND = "resend"


class SmsProviderName(StrEnum):
    CONSOLE = "console"
    SANDBOX = "sandbox"
    HUBTEL = "hubtel"
    TWILIO = "twilio"


class PaymentProviderName(StrEnum):
    SANDBOX = "sandbox"
    MTN_MOMO = "mtn_momo"
    TELECEL_CASH = "telecel_cash"
    AIRTELTIGO_MONEY = "airteltigo_money"
    CARD_GATEWAY = "card_gateway"


class MapsProviderName(StrEnum):
    LOCAL = "local"
    GOOGLE = "google"
    MAPBOX = "mapbox"
    HERE = "here"


class CallsProviderName(StrEnum):
    # No service yet: nobody can call, and the apps show no call button.
    NONE = "none"
    SANDBOX = "sandbox"
    LIVEKIT = "livekit"


class Settings(BaseSettings):
    """Central, validated application settings.

    Instantiated once via :func:`get_settings` (cached). Never mutate a
    ``Settings`` instance after startup — configuration is treated as
    immutable for the lifetime of the process.
    """

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore",
    )

    # --- Application ---------------------------------------------------
    APP_ENV: AppEnv = AppEnv.DEVELOPMENT
    APP_NAME: str = "TroSky Backend"
    APP_VERSION: str = "0.1.0"
    DEBUG: bool = False
    API_PREFIX: str = "/api/v1"
    TIMEZONE_DISPLAY: str = "Africa/Accra"

    # --- Security / JWT --------------------------------------------------
    SECRET_KEY: SecretStr
    JWT_SIGNING_ALGORITHM: str = "HS256"
    JWT_SECRET_KEY: SecretStr | None = None
    JWT_PRIVATE_KEY: SecretStr | None = None
    JWT_PUBLIC_KEY: str | None = None
    JWT_ISSUER: str = "trosky.africa"
    JWT_AUDIENCE: str = "trosky-mobile-clients"
    ACCESS_TOKEN_TTL_SECONDS: int = Field(default=900, gt=0)
    REFRESH_TOKEN_TTL_SECONDS: int = Field(default=2_592_000, gt=0)
    # How often an open tracking WebSocket re-runs the full session check.
    # HTTP re-validates on every request; a socket has no requests, so this
    # bounds how long a logout, suspension or token expiry can go unnoticed.
    WS_AUTH_RECHECK_SECONDS: int = Field(default=30, gt=0, le=3600)
    # Open tracking WebSockets one account may hold at once (several phones,
    # a family watching a trip). Past it the new socket is refused, so one
    # account can't pile up sockets on a worker.
    WS_TRACK_MAX_SOCKETS_PER_USER: int = Field(default=5, ge=1, le=100)
    # How long a ticket from POST /auth/ws/ticket can wait before opening its
    # (one) socket.
    WS_TICKET_TTL_SECONDS: int = Field(default=60, ge=5, le=300)
    # The old ?token=<access token> on the tracking socket and the admin live
    # stream. Deprecated: the token lands in proxy, edge and dev-server logs.
    # Turn off once the apps and the dashboard open them with ?ticket=.
    WS_QUERY_TOKEN_ALLOWED: bool = True

    # --- Database --------------------------------------------------------
    DATABASE_URL: str
    DATABASE_URL_SYNC: str
    DATABASE_POOL_SIZE: int = Field(default=10, ge=1)
    DATABASE_MAX_OVERFLOW: int = Field(default=20, ge=0)
    DATABASE_POOL_TIMEOUT_SECONDS: int = Field(default=30, ge=1)
    DATABASE_ECHO: bool = False

    # --- Redis -------------------------------------------------------------
    REDIS_URL: str = "redis://localhost:6379/0"
    REDIS_MAX_CONNECTIONS: int = Field(default=50, ge=1)

    # --- Celery ---------------------------------------------------------
    CELERY_BROKER_URL: str = "redis://localhost:6379/1"
    CELERY_RESULT_BACKEND: str = "redis://localhost:6379/2"

    # --- Object storage --------------------------------------------------
    S3_ENDPOINT: str = "http://localhost:9000"
    S3_REGION: str = "us-east-1"
    S3_BUCKET: str = "trosky-documents"
    S3_ACCESS_KEY: str = ""
    S3_SECRET_KEY: SecretStr = SecretStr("")
    S3_USE_SSL: bool = False
    S3_PRESIGNED_URL_TTL_SECONDS: int = Field(default=300, gt=0)
    MAX_UPLOAD_SIZE_BYTES: int = Field(default=10 * 1024 * 1024, gt=0)
    ALLOWED_UPLOAD_MIME_TYPES: str = "image/jpeg,image/png,application/pdf"

    # --- Firebase ----------------------------------------------------------
    FIREBASE_CREDENTIALS_JSON: str = ""
    FIREBASE_CREDENTIALS_PATH: str = ""
    FIREBASE_ENABLED: bool = False

    # --- Email -----------------------------------------------------------
    EMAIL_PROVIDER: EmailProviderName = EmailProviderName.CONSOLE
    # TroSky's contact address (team decision, 2026-12-17): it has no domain
    # of its own yet. Set the address verified with the email service.
    EMAIL_FROM_ADDRESS: str = "troskiconnectgh@gmail.com"
    EMAIL_SMTP_HOST: str = "localhost"
    EMAIL_SMTP_PORT: int = 1025
    EMAIL_SMTP_USERNAME: str = ""
    EMAIL_SMTP_PASSWORD: SecretStr = SecretStr("")
    EMAIL_SMTP_USE_TLS: bool = False
    # How often an idle connection to the SMTP server is checked (NOOP) and,
    # if none is left, a new one opened -- so a verification code never
    # waits for a connect and login (~1.5 s to Gmail). 0 turns it off.
    EMAIL_SMTP_KEEPALIVE_SECONDS: int = Field(default=40, ge=0, le=3600)
    # Brevo or Resend: the API key, and the name the mail comes from.
    # EMAIL_FROM_ADDRESS must be a sender (or domain) verified with them.
    EMAIL_API_KEY: SecretStr = SecretStr("")
    EMAIL_FROM_NAME: str = "TroSky"

    # --- SMS ---------------------------------------------------------------
    SMS_PROVIDER: SmsProviderName = SmsProviderName.CONSOLE
    SMS_SENDER_ID: str = "TroSky"
    SMS_API_KEY: SecretStr = SecretStr("")
    SMS_API_SECRET: SecretStr = SecretStr("")
    SMS_BASE_URL: str = ""

    # --- Payments ----------------------------------------------------------
    PAYMENTS_ACTIVE_PROVIDER: PaymentProviderName = PaymentProviderName.SANDBOX
    # The built-in sandbox approves a mobile money payment this many seconds
    # after it starts, unless the payer number ends in 0000 (declined at
    # once) or 9999 (never answers). Never applied with APP_ENV=production:
    # there a sandbox payment stays pending, as no money moves.
    PAYMENTS_SANDBOX_AUTO_APPROVE_SECONDS: int = Field(default=5, ge=0)
    PAYMENTS_DEFAULT_CURRENCY: str = "GHS"
    # Who issues receipts (GET /bookings/{id}/receipt). The address and the
    # tax identification number are printed only once they are set.
    RECEIPT_ISSUER_NAME: str = "TroSky"
    RECEIPT_ISSUER_ADDRESS: str = ""
    RECEIPT_ISSUER_TIN: str = ""
    # The passenger pays the fare and nothing on top. The driver keeps
    # DRIVER_EARNINGS_SHARE_PERCENT of it and TroSky the rest; the platform
    # fee is a part of TroSky's rest, kept apart in the reports.
    PLATFORM_FEE_PERCENT: Decimal = Field(default=Decimal("3.00"), ge=0, le=100)
    # An extra charge per seat on top of the fare, all of it TroSky's. Off.
    PLATFORM_FEE_FLAT_PER_SEAT: Decimal = Field(default=Decimal("0.00"), ge=0)
    # Off the fare for paying by MoMo, card or wallet instead of cash. TroSky
    # bears it: the driver's share is of the full fare.
    DIGITAL_DISCOUNT_PERCENT: Decimal = Field(default=Decimal("5"), ge=0, le=50)

    # --- Cash (see app.services.cash_service) -------------------------------
    CASH_PAYMENTS_ENABLED: bool = True
    # A cash seat is kept with nothing paid, so how much one person can hold
    # is limited: seats per booking, and bookings not yet paid for.
    CASH_MAX_SEATS: int = Field(default=4, ge=1, le=50)
    CASH_MAX_OPEN_BOOKINGS: int = Field(default=1, ge=1, le=20)
    # Reported by drivers as not paying this many times within the window:
    # no more cash.
    CASH_UNPAID_LIMIT: int = Field(default=2, ge=1)
    CASH_UNPAID_WINDOW_DAYS: int = Field(default=90, ge=1)
    # A driver owing TroSky this much from cash trips gets no more of them
    # until they pay it down.
    CASH_DRIVER_DEBT_LIMIT_GHS: Decimal = Field(default=Decimal("50.00"), gt=0)

    # --- Fare sharing (see app.services.fare_service) ---------------------
    # Distance pro-rating is always on; FARE_SHARING_ENABLED controls only
    # whether the segment cost is then divided between the passengers
    # aboard. The floor stops a full bus pricing a seat into the ground:
    # 0.25 means nobody ever pays less than a quarter of the solo fare.
    FARE_SHARING_ENABLED: bool = True
    # Search shows, and booking accepts, trips already on the road (from stops
    # still ahead of the vehicle). Switched by the book_moving_trips flag.
    BOOK_MOVING_TRIPS_ENABLED: bool = True
    FARE_SHARING_MIN_RATIO: Decimal = Field(default=Decimal("0.25"), gt=0, le=1)
    FARE_MINIMUM_AMOUNT: Decimal = Field(default=Decimal("1.00"), ge=0)

    # --- GPS pickup ---------------------------------------------------------
    # A passenger's device location is the default pickup: the backend snaps
    # it to the nearest stop within walking distance. An explicitly chosen
    # stop always wins over coordinates, so manual selection overrides GPS.
    PICKUP_MAX_WALK_METERS: int = Field(default=1000, gt=0, le=20_000)
    PICKUP_NEARBY_LIMIT: int = Field(default=5, gt=0, le=50)
    PAYMENTS_WEBHOOK_SIGNING_SECRET: SecretStr
    # MTN MoMo Collections (app.providers.payments.mtn_momo). API_KEY is the
    # API user's id, API_SECRET its API key; scripts/momo_sandbox_setup.py
    # makes a sandbox pair from the subscription key.
    PAYMENTS_MTN_MOMO_BASE_URL: str = "https://sandbox.momodeveloper.mtn.com"
    PAYMENTS_MTN_MOMO_API_KEY: SecretStr = SecretStr("")
    PAYMENTS_MTN_MOMO_API_SECRET: SecretStr = SecretStr("")
    PAYMENTS_MTN_MOMO_SUBSCRIPTION_KEY: SecretStr = SecretStr("")
    # "sandbox" for MTN's sandbox; Ghana's live environment is "mtnghana".
    PAYMENTS_MTN_MOMO_TARGET_ENVIRONMENT: str = "sandbox"
    # The currency sent to MTN, when not the payment's own: the sandbox
    # accepts only EUR. Empty: the payment's currency (GHS).
    PAYMENTS_MTN_MOMO_CURRENCY: str = ""
    # Where MTN posts the outcome of a payment, on the API user's callback
    # host: https://<host>/api/v1/payments/webhooks/mtn_momo. Empty: none is
    # asked for, and payments are confirmed by polling MTN.
    PAYMENTS_MTN_MOMO_CALLBACK_URL: str = ""
    PAYMENTS_TELECEL_CASH_BASE_URL: str = ""
    PAYMENTS_TELECEL_CASH_API_KEY: SecretStr = SecretStr("")
    PAYMENTS_TELECEL_CASH_API_SECRET: SecretStr = SecretStr("")
    PAYMENTS_AIRTELTIGO_BASE_URL: str = ""
    PAYMENTS_AIRTELTIGO_API_KEY: SecretStr = SecretStr("")
    PAYMENTS_AIRTELTIGO_API_SECRET: SecretStr = SecretStr("")
    PAYMENTS_CARD_GATEWAY_BASE_URL: str = ""
    PAYMENTS_CARD_GATEWAY_PUBLIC_KEY: str = ""
    PAYMENTS_CARD_GATEWAY_SECRET_KEY: SecretStr = SecretStr("")

    # --- Maps / ETA ------------------------------------------------------
    MAPS_PROVIDER: MapsProviderName = MapsProviderName.LOCAL
    MAPS_API_KEY: SecretStr = SecretStr("")

    # --- Calls between a passenger and their driver (app.services.call_service)
    # They talk through the app over LiveKit; neither sees the other's number.
    # LiveKit's address (wss://...) and API key pair, from its project page.
    CALLS_PROVIDER: CallsProviderName = CallsProviderName.NONE
    LIVEKIT_URL: str = ""
    LIVEKIT_API_KEY: str = ""
    LIVEKIT_API_SECRET: SecretStr = SecretStr("")
    # How long a call rings, and how long one may last: LiveKit is paid by
    # the minute, so a call nobody hangs up must end.
    CALL_RING_SECONDS: int = Field(default=45, ge=15, le=120)
    CALL_MAX_SECONDS: int = Field(default=600, ge=60, le=3600)
    # Calls open this long before departure and close when the trip ends or
    # the passenger gets off.
    CALLS_OPEN_MINUTES_BEFORE: int = Field(default=120, ge=0, le=24 * 60)

    # --- CORS / hosts --------------------------------------------------
    CORS_ALLOWED_ORIGINS: str = "http://localhost:3000"
    TRUSTED_HOSTS: str = "localhost,127.0.0.1"
    # Reverse proxies whose X-Forwarded-For may be believed: comma-separated
    # IPs or CIDRs. Empty means none -- the TCP peer is taken as the client
    # and forwarded headers, which any client can forge, are ignored. Behind
    # a proxy this MUST cover the proxy's addresses, or every client shares
    # the proxy's single rate-limit bucket. See app.core.client_ip.
    TRUSTED_PROXY_CIDRS: str = ""

    # --- Logging / observability -----------------------------------------
    LOG_LEVEL: str = "INFO"
    LOG_JSON: bool = True
    OTEL_ENABLED: bool = False
    OTEL_EXPORTER_OTLP_ENDPOINT: str = "http://localhost:4318"
    OTEL_SERVICE_NAME: str = "trosky-backend"
    METRICS_ENABLED: bool = True
    # `/metrics` names every route and counts payments, bookings and SOS
    # alerts, so it is not public: a scraper sends this as a bearer token
    # (`Authorization: Bearer <token>`). Empty: `/metrics` answers 404 to
    # everyone, and the counters are still kept.
    METRICS_TOKEN: SecretStr = SecretStr("")
    EXPOSE_HEALTH_DETAILS: bool = True
    # Alerts (app/core/alerts.py, docs/deploy-render.md "Alerts"): the ping
    # key of the Healthchecks.io project that emails someone when something
    # breaks. Anyone holding it can ping the checks, so it is a secret.
    # Empty: no alerts, and requests aren't counted for them.
    HEALTHCHECKS_PING_KEY: SecretStr = SecretStr("")
    HEALTHCHECKS_PING_URL: str = "https://hc-ping.com"

    # --- Earnings / withdrawals -------------------------------------------
    DRIVER_EARNINGS_SHARE_PERCENT: Decimal = Field(default=Decimal("75.00"), ge=0, le=100)
    # Pay a driver at once only for passengers whose ticket was scanned; an
    # admin releases the rest (app.services.held_earnings_service).
    HOLD_UNSCANNED_EARNINGS: bool = True
    # Payouts go only to a number the person confirmed with a code. Left out,
    # that is as soon as codes can really be texted (SMS_PROVIDER hubtel or
    # twilio): before then nobody could confirm one.
    PAYOUT_NUMBER_MUST_BE_CONFIRMED: bool | None = None
    MIN_WITHDRAWAL_AMOUNT_GHS: Decimal = Field(default=Decimal("10.00"), gt=0)

    # --- Reservations / OTP / rate limits ---------------------------------
    SEAT_RESERVATION_HOLD_SECONDS: int = Field(default=600, gt=0)
    # A short ride chooses from the front seats and a long one from the back
    # (app/services/seat_zones.py). A ride covering less than this share of
    # the route is short. GET /trips/{id}/seats always says which seats to
    # offer; only with SEAT_ZONES_ENFORCED does a booking outside them fail.
    # Leave it off until the app offers those seats, or passengers will be
    # refused seats the app shows them as free.
    SEAT_ZONES_ENFORCED: bool = False
    SEAT_ZONE_NEAR_SHARE: float = Field(default=0.5, gt=0, lt=1)
    # Once a driver's insurance has expired they have this many days to renew
    # it before they are blocked from trips (app/services/insurance_service.py).
    # They are warned on these days after it expired, as a comma-separated list,
    # and reminded on these days before it expires.
    INSURANCE_GRACE_DAYS: int = Field(default=30, ge=0, le=365)
    INSURANCE_WARNING_DAYS: str = "1,7,14,21,25,28,29,30"
    INSURANCE_REMINDER_DAYS: str = "30,14,7,3,1"
    # A new booking waits for the trip's driver (or an admin) to accept it
    # before the passenger pays. Unanswered after the timeout, it is moved to
    # another trip going the same way, up to BOOKING_MAX_MOVES times, among
    # trips leaving within BOOKING_MOVE_WINDOW_MINUTES of the first.
    BOOKING_ACCEPTANCE_REQUIRED: bool = True
    BOOKING_ACCEPT_TIMEOUT_SECONDS: int = Field(default=120, ge=15, le=3600)
    BOOKING_MAX_MOVES: int = Field(default=3, ge=0, le=10)
    BOOKING_MOVE_WINDOW_MINUTES: int = Field(default=60, ge=0, le=24 * 60)
    # A paid booking whose passengers weren't there when the vehicle came is
    # moved to the next vehicle on the same stretch, not refunded, up to
    # NO_SHOW_MAX_MOVES times. Miss the last one and they have
    # NO_SHOW_CANCEL_MINUTES to cancel before it is cancelled for them. Either
    # way NO_SHOW_REFUND_PERCENT of what they paid comes back, the last
    # vehicle's driver gets NO_SHOW_DRIVER_PERCENT and TroSky the rest. The
    # next vehicle is one reaching the pickup NO_SHOW_MIN_GAP_MINUTES from now or later, so
    # they have time to get there. With none in sight the booking waits, for
    # NO_SHOW_WAIT_HOURS at most; the team then decides about the money.
    NO_SHOW_MAX_MOVES: int = Field(default=3, ge=0, le=10)
    NO_SHOW_CANCEL_MINUTES: int = Field(default=5, ge=0, le=24 * 60)
    NO_SHOW_REFUND_PERCENT: Decimal = Field(default=Decimal("90"), gt=0, le=100)
    NO_SHOW_DRIVER_PERCENT: Decimal = Field(default=Decimal("5"), ge=0, le=100)
    NO_SHOW_MIN_GAP_MINUTES: int = Field(default=10, ge=0, le=240)
    NO_SHOW_WAIT_HOURS: int = Field(default=72, ge=1, le=24 * 14)
    # The waiting list for a stretch whose vehicles are all full
    # (app/services/waiting_list_service.py). A free seat is one person's turn
    # for WAITING_LIST_OFFER_MINUTES; letting WAITING_LIST_MAX_MISSED turns go
    # by ends their wait. A person can wait for WAITING_LIST_MAX rides at once,
    # up to WAITING_LIST_DAYS_AHEAD days ahead. Only vehicles reaching the
    # pickup in WAITING_LIST_MIN_GAP_MINUTES or more count.
    WAITING_LIST_OFFER_MINUTES: int = Field(default=10, ge=1, le=24 * 60)
    WAITING_LIST_MAX_MISSED: int = Field(default=3, ge=1, le=20)
    WAITING_LIST_MAX: int = Field(default=5, ge=1, le=50)
    WAITING_LIST_DAYS_AHEAD: int = Field(default=30, ge=1, le=90)
    WAITING_LIST_MIN_GAP_MINUTES: int = Field(default=10, ge=0, le=240)
    # Trips offered to a passenger who has reached their stop: those leaving
    # from it within this many minutes.
    ONWARD_TRIPS_WINDOW_MINUTES: int = Field(default=120, ge=5, le=24 * 60)
    OTP_LENGTH: int = Field(default=6, ge=4, le=10)
    OTP_EXPIRATION_SECONDS: int = Field(default=300, gt=0)
    OTP_RESEND_COOLDOWN_SECONDS: int = Field(default=60, gt=0)
    OTP_MAX_ATTEMPTS: int = Field(default=5, gt=0)
    # Codes one phone number or email may ask for in 24 hours, per purpose:
    # caps what TroSky pays for texts, and how many codes can be guessed at.
    OTP_MAX_PER_DAY: int = Field(default=10, gt=0)
    # How verification codes (registration, login, password reset) reach
    # the user. "email" sends them to the account's email address instead
    # of by SMS -- for running without a paid SMS provider. Registration
    # then requires an email address.
    OTP_DELIVERY_CHANNEL: Literal["sms", "email"] = "sms"
    # Email domains a new account's address must be on, comma-separated.
    # While set, registration requires an email address on one of them
    # (by default a Gmail address). Empty accepts any domain, and no
    # email at all unless codes go by email.
    REGISTRATION_EMAIL_DOMAINS: str = "gmail.com,googlemail.com"
    # Send verification and password-reset codes after the response instead
    # of making the request wait for the mail/SMS server. A failed send is
    # logged, and the user can ask for a new code straight away.
    OTP_SEND_IN_BACKGROUND: bool = True
    # Accounts must prove their phone or email (by entering a code sent to
    # it) before they can log in with a password or book a seat.
    REQUIRE_VERIFIED_ACCOUNT: bool = True
    # Passengers share their location (the phone's GPS) when they sign up,
    # and it must be in one of these countries (ISO codes, comma-separated;
    # see app/utilities/regions.py). Empty switches the check off.
    PASSENGER_SIGNUP_COUNTRIES: str = "GH"
    # Profile photos (POST /users/me/avatar): JPEG/PNG up to this size,
    # served through signed URLs valid for this long.
    AVATAR_MAX_SIZE_BYTES: int = Field(default=5 * 1024 * 1024, gt=0)
    AVATAR_URL_TTL_SECONDS: int = Field(default=3600, gt=0, le=604800)
    # Ghana Card check (POST /users/me/ghana-card): each of its two photos
    # up to this size, and how many times a person may send it in 24 hours.
    GHANA_CARD_PHOTO_MAX_SIZE_BYTES: int = Field(default=5 * 1024 * 1024, gt=0)
    GHANA_CARD_TRIES_PER_DAY: int = Field(default=3, gt=0)
    FAVOURITE_ROUTES_MAX_PER_USER: int = Field(default=20, gt=0)
    # Home and work count towards it.
    FAVOURITE_PLACES_MAX_PER_USER: int = Field(default=20, gt=0)
    # Vehicles near me: ignore GPS positions older than this.
    NEARBY_VEHICLES_MAX_AGE_SECONDS: int = Field(default=300, gt=0)
    # "~3 min away" on search results: a vehicle's own reported speed when
    # it is moving, else this (Accra traffic, stops included).
    PICKUP_ETA_AVERAGE_SPEED_KMH: Decimal = Field(default=Decimal("25"), gt=0)
    # Search ranks and pages in memory, so it looks at no more trips than this.
    TRIP_SEARCH_MAX_CANDIDATES: int = Field(default=500, gt=0, le=5000)
    # Live-trip links passengers share with family (POST /bookings/{id}/share).
    TRIP_SHARE_LINK_TTL_SECONDS: int = Field(default=12 * 3600, gt=0, le=7 * 86400)
    # Where shared links point. Unset: the backend's own read-only page.
    TRIP_SHARE_BASE_URL: str | None = None
    PAYMENT_METHODS_MAX_PER_USER: int = Field(default=10, gt=0)
    # Bookings one person may have holding seats and not yet paid, at once:
    # more would let one phone empty the vehicles of a whole route.
    UNPAID_BOOKINGS_MAX_PER_USER: int = Field(default=2, gt=0)
    # Each is texted on an SOS, at TroSky's cost.
    EMERGENCY_CONTACTS_MAX_PER_USER: int = Field(default=5, gt=0)
    # The operations team's own phones, texted on every SOS (comma-separated).
    SOS_ONCALL_PHONE_NUMBERS: str = ""
    # Text people about an SOS after answering the phone that raised it.
    SOS_SEND_IN_BACKGROUND: bool = True
    INCIDENT_PHOTO_MAX_SIZE_BYTES: int = Field(default=8 * 1024 * 1024, gt=0)
    PASSWORD_RESET_TOKEN_TTL_SECONDS: int = Field(default=1800, gt=0)
    # Wrong passwords lock one account from one IP address for
    # LOGIN_LOCKOUT_SECONDS after LOGIN_MAX_FAILED_ATTEMPTS, so nobody can lock
    # someone else out by typing their number with wrong passwords. The whole
    # account locks only after LOGIN_ACCOUNT_MAX_FAILED_ATTEMPTS in a row from
    # anywhere: a guess spread over many addresses.
    LOGIN_MAX_FAILED_ATTEMPTS: int = Field(default=5, gt=0)
    LOGIN_ACCOUNT_MAX_FAILED_ATTEMPTS: int = Field(default=50, gt=0)
    LOGIN_LOCKOUT_SECONDS: int = Field(default=900, gt=0)
    # A wallet adjustment or payout of this many cedis or more, and any
    # change to fees or the drivers' share, waits for a second admin
    # (app.services.second_approval_service).
    SECOND_APPROVAL_FROM_AMOUNT: Decimal = Field(default=Decimal("1000.00"), gt=0)

    # A team member's session (admin, staff) ends after this long without
    # activity, and this long after sign-in at most (app.services.session_limits).
    ADMIN_SESSION_IDLE_SECONDS: int = Field(default=1800, ge=60)
    ADMIN_SESSION_MAX_SECONDS: int = Field(default=12 * 3600, ge=300)
    # Two-step sign-in (app.services.mfa_service). On: team members and fleet
    # owners without an authenticator app can only set one up (403
    # MFA_SETUP_REQUIRED elsewhere). Off until their apps can do it.
    MFA_ENFORCED: bool = False
    # How long after the last authenticator code a sensitive action (money,
    # roles) goes ahead without asking for a new one.
    MFA_STEP_UP_SECONDS: int = Field(default=900, ge=60, le=86_400)
    # The step between a right password and the authenticator code.
    MFA_CHALLENGE_TTL_SECONDS: int = Field(default=300, ge=60, le=900)
    MFA_CHALLENGE_MAX_ATTEMPTS: int = Field(default=5, ge=1, le=10)
    # The name authenticator apps show next to the codes.
    MFA_ISSUER: str = Field(default="TroSky", min_length=1, max_length=40)
    RATE_LIMIT_DEFAULT_PER_MINUTE: int = Field(default=60, gt=0)
    RATE_LIMIT_OVERRIDES: str = Field(
        default="",
        description=(
            "Per-rule overrides for app.core.ratelimit.DEFAULT_RULES, as "
            "'rule:limit:window_seconds' entries separated by commas — e.g. "
            "'auth:register:100:3600,auth:login:100:300'. Intended for loosening "
            "limits in development; production should keep the stricter defaults."
        ),
    )

    # --- Password policy (configurable, applied at registration & reset) --
    PASSWORD_MIN_LENGTH: int = Field(default=8, ge=8)
    PASSWORD_REQUIRE_UPPERCASE: bool = True
    PASSWORD_REQUIRE_LOWERCASE: bool = True
    PASSWORD_REQUIRE_DIGIT: bool = True
    PASSWORD_REQUIRE_SYMBOL: bool = False
    # Passwords hashed or checked at once, per server process. Each takes
    # 64 MiB and a lot of CPU (app.core.security): more sign-ins than this
    # queue rather than running a small server out of memory.
    PASSWORD_HASH_CONCURRENCY: int = Field(default=2, ge=1, le=32)

    # --- GPS -----------------------------------------------------------
    GPS_UPDATE_MIN_INTERVAL_SECONDS: int = Field(default=5, gt=0)
    GPS_STALE_THRESHOLD_SECONDS: int = Field(default=30, gt=0)
    GPS_MAX_PLAUSIBLE_SPEED_KMH: int = Field(default=140, gt=0)
    GPS_RAW_RETENTION_DAYS: int = Field(default=30, gt=0)
    # Website enquiries closed this many months ago are deleted by a daily job
    # (app.workers.tasks.website).
    WEBSITE_ENQUIRY_RETENTION_MONTHS: int = Field(default=12, ge=1)

    # --- Deleted accounts ------------------------------------------------
    # Days after someone deletes their account until their name, phone
    # number, email, birth date and gender are erased. Unset: kept. Erasing
    # can't be undone, and turning it on covers accounts deleted before.
    ACCOUNT_ERASE_AFTER_DAYS: int | None = Field(default=None, ge=0)

    # --- Trips changing status on their own (app.services.trip_autopilot) --
    # Off: only drivers and admins change a trip's status, as before 0.22.0.
    TRIP_AUTO_STATUS_ENABLED: bool = True
    # How long before departure the driver's phone may send positions, and
    # a vehicle at the first stop puts its trip into boarding.
    TRIP_AUTO_WINDOW_MINUTES: int = Field(default=30, ge=0, le=240)
    # A vehicle this close to a stop is at it.
    TRIP_AT_STOP_METERS: int = Field(default=150, gt=0)
    # A vehicle this far from the first stop, and as far along the route,
    # has left: its trip is in progress.
    TRIP_LEFT_STOP_METERS: int = Field(default=300, gt=0)
    # Standing this long within TRIP_STILL_METERS, away from any stop,
    # pauses a trip; moving further than TRIP_STILL_METERS resumes it.
    TRIP_AUTO_PAUSE_MINUTES: int = Field(default=20, gt=0)
    TRIP_STILL_METERS: int = Field(default=50, gt=0)
    # At the last stop this long, or silent this long once there: arrived.
    TRIP_ARRIVAL_MINUTES: int = Field(default=3, ge=0)
    TRIP_ARRIVAL_SILENCE_MINUTES: int = Field(default=10, gt=0)
    # A trip not started this long after its departure time raises an alert
    # for the operations team, and is cancelled later still (0: never) if
    # nothing has been heard from its vehicle. From the alert on, trip search
    # no longer says when it will reach a pickup (reaches_pickup_at: null).
    TRIP_NOT_STARTED_ALERT_MINUTES: int = Field(default=15, gt=0)
    TRIP_NOT_STARTED_CANCEL_MINUTES: int = Field(default=120, ge=0)

    # --- Ticketing -----------------------------------------------------
    TICKET_QR_SIGNING_SECRET: SecretStr
    # Passengers board by scanning the code the driver's phone shows. It is
    # signed with a key derived from TICKET_QR_SIGNING_SECRET, names the
    # trip and its driver, and changes every BOARDING_CODE_ROTATE_SECONDS;
    # one is accepted until the end of the window after the one it was
    # made in, so it lives at most twice that long.
    BOARDING_CODE_ROTATE_SECONDS: int = Field(default=30, ge=10, le=120)
    # The driver may show the code this long before a scheduled departure.
    BOARDING_OPENS_MINUTES: int = Field(default=60, ge=0, le=240)
    # The passenger's phone must be this close to the vehicle's last
    # position, when that position is fresher than the age below.
    BOARDING_MAX_DISTANCE_METERS: int = Field(default=200, ge=25, le=2000)
    BOARDING_LOCATION_MAX_AGE_SECONDS: int = Field(default=120, ge=10, le=900)

    # --- Drivers going online and offline ----------------------------
    # On: a booking for an offline driver's trip isn't put to them; it is
    # moved to another vehicle at the next sweep, and moves skip offline
    # drivers. Off (the default until the driver app ships the switch):
    # booking requests ignore the switch, as before. A driver can never go
    # offline with a trip under way or passengers aboard either way.
    DRIVER_ONLINE_REQUIRED_FOR_REQUESTS: bool = False
    # An online driver whose app hasn't called for this long (a dead phone, no
    # signal) and who left a booking request unanswered meanwhile is taken
    # offline, unless they have a trip under way or anyone aboard. 0: never.
    DRIVER_SILENT_OFFLINE_MINUTES: int = Field(default=30, ge=0, le=24 * 60)

    # --- Request limits --------------------------------------------------
    MAX_REQUEST_BODY_BYTES: int = Field(default=5 * 1024 * 1024, gt=0)
    REQUEST_TIMEOUT_SECONDS: int = Field(default=30, gt=0)

    # --- Security headers (app/middleware/security_headers.py) -----------
    # How long a browser keeps to HTTPS for the API after seeing it once
    # (Strict-Transport-Security). 0 leaves the header out.
    SECURITY_HSTS_SECONDS: int = Field(default=365 * 24 * 3600, ge=0)

    # ------------------------------------------------------------------
    # Derived helpers
    # ------------------------------------------------------------------
    @property
    def payout_numbers_need_a_code(self) -> bool:
        if self.PAYOUT_NUMBER_MUST_BE_CONFIRMED is not None:
            return self.PAYOUT_NUMBER_MUST_BE_CONFIRMED
        return self.SMS_PROVIDER in (SmsProviderName.HUBTEL, SmsProviderName.TWILIO)

    @property
    def is_production(self) -> bool:
        return self.APP_ENV == AppEnv.PRODUCTION

    @property
    def insurance_warning_days(self) -> list[int]:
        return [int(day) for day in self.INSURANCE_WARNING_DAYS.split(",") if day.strip()]

    @property
    def insurance_reminder_days(self) -> list[int]:
        return [int(day) for day in self.INSURANCE_REMINDER_DAYS.split(",") if day.strip()]

    @property
    def cors_origins(self) -> list[str]:
        return [o.strip() for o in self.CORS_ALLOWED_ORIGINS.split(",") if o.strip()]

    @property
    def trusted_hosts(self) -> list[str]:
        return [h.strip() for h in self.TRUSTED_HOSTS.split(",") if h.strip()]

    @property
    def trusted_proxy_networks(self) -> list[ipaddress.IPv4Network | ipaddress.IPv6Network]:
        return [
            ipaddress.ip_network(entry.strip(), strict=False)
            for entry in self.TRUSTED_PROXY_CIDRS.split(",")
            if entry.strip()
        ]

    @property
    def registration_email_domains(self) -> frozenset[str]:
        """Parsed ``REGISTRATION_EMAIL_DOMAINS``, lower-cased; empty means
        any domain is accepted."""
        return frozenset(
            entry.strip().lstrip("@").lower()
            for entry in self.REGISTRATION_EMAIL_DOMAINS.split(",")
            if entry.strip()
        )

    @property
    def passenger_signup_countries(self) -> frozenset[str]:
        """Parsed ``PASSENGER_SIGNUP_COUNTRIES``, upper-cased; empty means
        a passenger may sign up from anywhere, without a location."""
        return frozenset(
            entry.strip().upper()
            for entry in self.PASSENGER_SIGNUP_COUNTRIES.split(",")
            if entry.strip()
        )

    @property
    def rate_limit_overrides(self) -> dict[str, tuple[int, int]]:
        """Parsed ``RATE_LIMIT_OVERRIDES``, keyed by rule name. Rule names
        themselves contain a colon (``auth:register``), so each entry is
        split from the right: the last two fields are limit and window."""
        overrides: dict[str, tuple[int, int]] = {}
        for entry in self.RATE_LIMIT_OVERRIDES.split(","):
            entry = entry.strip()
            if not entry:
                continue
            name, _, rest = entry.rpartition(":")
            name, _, limit_part = name.rpartition(":")
            if not name:
                raise ValueError(f"Malformed RATE_LIMIT_OVERRIDES entry: {entry!r}")
            try:
                limit, window = int(limit_part), int(rest)
            except ValueError:
                raise ValueError(f"Malformed RATE_LIMIT_OVERRIDES entry: {entry!r}") from None
            if limit <= 0 or window <= 0:
                raise ValueError(f"RATE_LIMIT_OVERRIDES entry must be positive: {entry!r}")
            overrides[name] = (limit, window)
        return overrides

    @property
    def allowed_upload_mime_types(self) -> list[str]:
        return [m.strip() for m in self.ALLOWED_UPLOAD_MIME_TYPES.split(",") if m.strip()]

    @property
    def payments_default_currency_minor_unit(self) -> int:
        """GHS uses 2 decimal places (pesewas)."""
        return 2

    @property
    def jwt_effective_secret(self) -> SecretStr:
        return self.JWT_SECRET_KEY or self.SECRET_KEY

    # ------------------------------------------------------------------
    # Validators
    # ------------------------------------------------------------------
    @field_validator("TRUSTED_PROXY_CIDRS")
    @classmethod
    def _validate_trusted_proxy_cidrs(cls, value: str) -> str:
        for entry in value.split(","):
            if entry.strip():
                try:
                    ipaddress.ip_network(entry.strip(), strict=False)
                except ValueError as exc:
                    raise ValueError(f"TRUSTED_PROXY_CIDRS entry {entry.strip()!r}: {exc}") from exc
        return value

    @field_validator("PASSENGER_SIGNUP_COUNTRIES")
    @classmethod
    def _validate_signup_countries(cls, value: str) -> str:
        from app.utilities.regions import KNOWN_COUNTRIES

        unknown = {
            entry.strip().upper() for entry in value.split(",") if entry.strip()
        } - KNOWN_COUNTRIES
        if unknown:
            raise ValueError(
                f"PASSENGER_SIGNUP_COUNTRIES has countries without an outline: {sorted(unknown)}. "
                f"Known: {sorted(KNOWN_COUNTRIES)}."
            )
        return value

    @field_validator("PAYMENTS_DEFAULT_CURRENCY")
    @classmethod
    def _currency_must_be_ghs_for_mvp(cls, v: str) -> str:
        if v.upper() != "GHS":
            raise ValueError("Only GHS is supported for MVP monetary storage.")
        return v.upper()

    @model_validator(mode="after")
    def _email_api_key_given(self) -> Settings:
        """An HTTPS email provider without its key would fail every code it
        sends: refuse to start instead."""
        api_providers = (EmailProviderName.BREVO, EmailProviderName.RESEND)
        if self.EMAIL_PROVIDER in api_providers and not self.EMAIL_API_KEY.get_secret_value():
            raise ValueError(f"EMAIL_PROVIDER={self.EMAIL_PROVIDER} needs EMAIL_API_KEY.")
        return self

    @model_validator(mode="after")
    def _livekit_keys_given(self) -> Settings:
        """LiveKit without its address or keys would fail every call."""
        if self.CALLS_PROVIDER != CallsProviderName.LIVEKIT:
            return self
        if not self.LIVEKIT_URL.startswith(("wss://", "ws://")):
            raise ValueError("CALLS_PROVIDER=livekit needs LIVEKIT_URL, starting with wss://.")
        if self.is_production and not self.LIVEKIT_URL.startswith("wss://"):
            raise ValueError("LIVEKIT_URL must start with wss:// in production.")
        if not self.LIVEKIT_API_KEY or not self.LIVEKIT_API_SECRET.get_secret_value():
            raise ValueError("CALLS_PROVIDER=livekit needs LIVEKIT_API_KEY and LIVEKIT_API_SECRET.")
        return self

    @model_validator(mode="after")
    def _missed_vehicle_parts_fit(self) -> Settings:
        if self.NO_SHOW_REFUND_PERCENT + self.NO_SHOW_DRIVER_PERCENT > 100:
            raise ValueError(
                "NO_SHOW_REFUND_PERCENT and NO_SHOW_DRIVER_PERCENT can't add up to more than 100."
            )
        return self

    @model_validator(mode="after")
    def _cancel_after_the_alert(self) -> Settings:
        cancel = self.TRIP_NOT_STARTED_CANCEL_MINUTES
        if cancel and cancel <= self.TRIP_NOT_STARTED_ALERT_MINUTES:
            raise ValueError(
                "TRIP_NOT_STARTED_CANCEL_MINUTES must be 0 (never) or more than "
                "TRIP_NOT_STARTED_ALERT_MINUTES, so the team is alerted first."
            )
        return self

    @model_validator(mode="after")
    def _validate_production_safety(self) -> Settings:
        """Fail securely: refuse to boot with insecure config in production."""
        if not self.is_production:
            return self

        errors: list[str] = []
        if self.DEBUG:
            errors.append("DEBUG must be false in production")
        if self.EXPOSE_HEALTH_DETAILS:
            errors.append("EXPOSE_HEALTH_DETAILS must be false in production")

        if not self.payout_numbers_need_a_code:
            errors.append(
                "PAYOUT_NUMBER_MUST_BE_CONFIRMED must be on in production: set it to true, or "
                "SMS_PROVIDER to hubtel or twilio, which turns it on"
            )

        webhook_secret = self.PAYMENTS_WEBHOOK_SIGNING_SECRET.get_secret_value()
        secrets_to_check: dict[str, str] = {
            "SECRET_KEY": self.SECRET_KEY.get_secret_value(),
            "PAYMENTS_WEBHOOK_SIGNING_SECRET": webhook_secret,
            "TICKET_QR_SIGNING_SECRET": self.TICKET_QR_SIGNING_SECRET.get_secret_value(),
        }
        if self.JWT_SECRET_KEY is not None:
            secrets_to_check["JWT_SECRET_KEY"] = self.JWT_SECRET_KEY.get_secret_value()
        if self.METRICS_TOKEN.get_secret_value():
            secrets_to_check["METRICS_TOKEN"] = self.METRICS_TOKEN.get_secret_value()

        for name, value in secrets_to_check.items():
            if len(value) < 32:
                errors.append(f"{name} must be at least 32 characters in production")
            lowered = value.lower()
            if any(marker in lowered for marker in _INSECURE_DEFAULT_MARKERS):
                errors.append(f"{name} looks like a development placeholder value")

        if self.PAYMENTS_ACTIVE_PROVIDER == PaymentProviderName.SANDBOX:
            # The sandbox believes any payment callback, signed or not, so a
            # passenger could post "succeeded" for their own payment and
            # ride without paying.
            errors.append(
                "PAYMENTS_ACTIVE_PROVIDER=sandbox is not allowed in production: its "
                "payment callbacks are not verified"
            )
        elif not any(
            [
                self.PAYMENTS_MTN_MOMO_API_KEY.get_secret_value(),
                self.PAYMENTS_TELECEL_CASH_API_KEY.get_secret_value(),
                self.PAYMENTS_AIRTELTIGO_API_KEY.get_secret_value(),
                self.PAYMENTS_CARD_GATEWAY_SECRET_KEY.get_secret_value(),
            ]
        ):
            errors.append(
                f"PAYMENTS_ACTIVE_PROVIDER={self.PAYMENTS_ACTIVE_PROVIDER} requires provider "
                "credentials to be configured"
            )

        if errors:
            joined = "; ".join(errors)
            raise ValueError(f"Insecure production configuration detected: {joined}")
        return self


@lru_cache
def get_settings() -> Settings:
    """Return the process-wide cached settings instance.

    Cached via ``lru_cache`` so configuration is parsed and validated exactly
    once per process. Tests override this via FastAPI's dependency-override
    mechanism or by clearing the cache explicitly (``get_settings.cache_clear()``).
    """
    return Settings()


# Money helpers -----------------------------------------------------------
MINOR_UNITS_PER_GHS = Decimal(100)

MoneyAmount = Annotated[Decimal, Field(max_digits=14, decimal_places=2)]


def to_minor_units(amount: Decimal) -> int:
    """Convert a Decimal GHS amount to integer minor units (pesewas)."""
    return int((amount * MINOR_UNITS_PER_GHS).to_integral_value())


def from_minor_units(amount: int) -> Decimal:
    """Convert integer minor units (pesewas) to a Decimal GHS amount."""
    return (Decimal(amount) / MINOR_UNITS_PER_GHS).quantize(Decimal("0.01"))


def redact_secrets(data: dict[str, Any]) -> dict[str, Any]:
    """Best-effort redaction helper for logging dict payloads."""
    sensitive_markers = (
        "password",
        "secret",
        "token",
        "otp",
        "pin",
        "cvv",
        "card_number",
        "authorization",
        "api_key",
        "private_key",
    )
    redacted: dict[str, Any] = {}
    for key, value in data.items():
        if isinstance(value, dict):
            redacted[key] = redact_secrets(value)
        elif any(marker in key.lower() for marker in sensitive_markers):
            redacted[key] = "***REDACTED***"
        else:
            redacted[key] = value
    return redacted
