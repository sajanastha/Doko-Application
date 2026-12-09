from dotenv import load_dotenv
"""
Django settings for config project.
"""

import os
import secrets
from datetime import timedelta
from pathlib import Path
from django.core.exceptions import ImproperlyConfigured

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env", override=True)


def _env_list(name, default=""):
    return [
        item.strip()
        for item in os.environ.get(name, default).split(",")
        if item.strip()
    ]


ENVIRONMENT = os.environ.get("DJANGO_ENV", "development").strip().lower()
IS_PRODUCTION = ENVIRONMENT == "production"

if IS_PRODUCTION:
    required_production_vars = [
        "DJANGO_SECRET_KEY",
        "DOKO_DB_NAME",
        "DOKO_DB_USER",
        "DOKO_DB_PASSWORD",
        "DOKO_DB_HOST",
        "DOKO_DB_PORT",
        "DJANGO_ALLOWED_HOSTS",
        "DJANGO_CSRF_TRUSTED_ORIGINS",
    ]

    missing_production_vars = [
        name for name in required_production_vars
        if not os.environ.get(name, "").strip()
    ]

    if missing_production_vars:
        raise ImproperlyConfigured(
            "Missing required production environment variables: "
            + ", ".join(missing_production_vars)
            + ". Set these variables before starting Django in production."
        )


# Security settings

SECRET_KEY = os.environ.get("DJANGO_SECRET_KEY") or secrets.token_urlsafe(64)

DEBUG = os.environ.get(
    "DJANGO_DEBUG", "False"
).strip().lower() in {"1", "true", "yes", "on"}

ALLOWED_HOSTS = _env_list(
    "DJANGO_ALLOWED_HOSTS",
    "127.0.0.1,localhost,10.0.2.2",
)

CSRF_TRUSTED_ORIGINS = _env_list(
    "DJANGO_CSRF_TRUSTED_ORIGINS",
    "http://127.0.0.1:8000,http://localhost:8000",
)


# Application definition

INSTALLED_APPS = [
    'daphne',
    'channels',

    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',

    'rest_framework',
    'rest_framework_simplejwt',
    'rest_framework_simplejwt.token_blacklist',

    'corsheaders',

    'api',
    'users',
    'marketplace',
    'orders',
    'chat',
    'notifications',
    'reports',
    'adminpanel',
]


# Middleware

MIDDLEWARE = [
    'django.middleware.security.SecurityMiddleware',
    'whitenoise.middleware.WhiteNoiseMiddleware',

    'django.contrib.sessions.middleware.SessionMiddleware',

    'corsheaders.middleware.CorsMiddleware',

    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]


# Nile PostgreSQL token blacklist migration configuration

MIGRATION_MODULES = {
    'token_blacklist': 'config.token_blacklist_migrations',
}


ROOT_URLCONF = 'config.urls'

TEMPLATES = [
    {
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'DIRS': [],
        'APP_DIRS': True,
        'OPTIONS': {
            'context_processors': [
                'django.template.context_processors.request',
                'django.contrib.auth.context_processors.auth',
                'django.contrib.messages.context_processors.messages',
            ],
        },
    },
]

WSGI_APPLICATION = 'config.wsgi.application'
ASGI_APPLICATION = 'config.asgi.application'


# Database - Nile PostgreSQL

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.postgresql',
        'NAME': os.environ.get("DOKO_DB_NAME", ""),
        'USER': os.environ.get("DOKO_DB_USER", ""),
        'PASSWORD': os.environ.get("DOKO_DB_PASSWORD", ""),
        'HOST': os.environ.get("DOKO_DB_HOST", ""),
        'PORT': os.environ.get("DOKO_DB_PORT", ""),
        'OPTIONS': {
            'sslmode': os.environ.get("DOKO_DB_SSLMODE", "require"),
        },
    }
}


# Password validation

AUTH_PASSWORD_VALIDATORS = [
    {
        'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator',
    },
]


# Internationalization

LANGUAGE_CODE = 'en-us'
TIME_ZONE = 'UTC'
USE_I18N = True
USE_TZ = True


# Static files

STATIC_URL = 'static/'
STATIC_ROOT = BASE_DIR / "staticfiles"

MEDIA_URL = '/media/'
MEDIA_ROOT = BASE_DIR / 'media'

# Report evidence is stored outside MEDIA_ROOT and served only by the staff view.
PRIVATE_MEDIA_ROOT = BASE_DIR / 'private_media'

STORAGES = {
    "default": {
        "BACKEND": "django.core.files.storage.FileSystemStorage"
    },
    "staticfiles": {
        "BACKEND": (
            "whitenoise.storage.CompressedManifestStaticFilesStorage"
            if IS_PRODUCTION
            else "django.contrib.staticfiles.storage.StaticFilesStorage"
        ),
    },
}


# Production logging

if IS_PRODUCTION:
    LOGGING = {
        'version': 1,
        'disable_existing_loggers': False,
        'formatters': {
            'verbose': {
                'format': '{levelname} {asctime} {module} {message}',
                'style': '{',
            },
            'simple': {
                'format': '{levelname} {message}',
                'style': '{',
            },
        },
        'handlers': {
            'console': {
                'class': 'logging.StreamHandler',
                'formatter': 'verbose',
            },
        },
        'root': {
            'handlers': ['console'],
            'level': 'INFO',
        },
        'loggers': {
            'django': {
                'handlers': ['console'],
                'level': 'INFO',
                'propagate': False,
            },
            'django.request': {
                'handlers': ['console'],
                'level': 'ERROR',
                'propagate': False,
            },
            'django.security': {
                'handlers': ['console'],
                'level': 'WARNING',
                'propagate': False,
            },
            'users': {
                'handlers': ['console'],
                'level': 'INFO',
                'propagate': False,
            },
            'marketplace': {
                'handlers': ['console'],
                'level': 'INFO',
                'propagate': False,
            },
            'orders': {
                'handlers': ['console'],
                'level': 'INFO',
                'propagate': False,
            },
        },
    }


# Email

MAILERS = {
    'default': {
        'BACKEND': 'django.core.mail.backends.console.EmailBackend',
    },
}


# Django REST Framework

REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': [
        'rest_framework_simplejwt.authentication.JWTAuthentication',
    ],
    'DEFAULT_PERMISSION_CLASSES': [
        'rest_framework.permissions.IsAuthenticated',
    ],
    'DEFAULT_THROTTLE_RATES': {
        'login': '5/min',
        'token_refresh': '10/min',
        'register': '3/hour',
        'logout': '10/min',
        'product_list': '60/min',
        'product_detail': '60/min',
        'product_create': '30/hour',
        'chat_conversation_list': '120/min',
        'chat_conversation_create': '30/hour',
        'chat_message': '120/min',
        'chat_read': '120/min',
        'report_create': '10/hour',
    },
}


# JWT Authentication

SIMPLE_JWT = {
    'ACCESS_TOKEN_LIFETIME': timedelta(minutes=15),
    'REFRESH_TOKEN_LIFETIME': timedelta(days=7),
    'ROTATE_REFRESH_TOKENS': True,
    'BLACKLIST_AFTER_ROTATION': True,
    'AUTH_HEADER_TYPES': ('Bearer',),
}


# CORS - Single configuration only

CORS_ALLOWED_ORIGINS = _env_list(
    "DJANGO_CORS_ALLOWED_ORIGINS",
    (
        "http://localhost:52069,http://127.0.0.1:52069"
        if not IS_PRODUCTION
        else ""
    ),
)

CORS_ALLOW_ALL_ORIGINS = False

if not IS_PRODUCTION:
    CORS_ALLOWED_ORIGIN_REGEXES = _env_list(
        "DJANGO_CORS_ALLOWED_ORIGIN_REGEXES",
        r"^http://(localhost|127\.0\.0\.1)(:\d+)?$",
    )


# Channels / WebSocket configuration

CHANNEL_LAYER_BACKEND = os.environ.get(
    "DOKO_CHANNEL_LAYER_BACKEND",
    "channels.layers.InMemoryChannelLayer",
)

CHANNEL_LAYERS = {
    "default": {
        "BACKEND": CHANNEL_LAYER_BACKEND,
    }
}

if "channels_redis" in CHANNEL_LAYER_BACKEND:
    CHANNEL_LAYERS["default"]["CONFIG"] = {
        "hosts": [
            os.environ.get(
                "DOKO_REDIS_URL",
                "redis://127.0.0.1:6379/0",
            )
        ],
    }


# WebSocket allowed origins

CHAT_ALLOWED_ORIGINS = _env_list(
    "DOKO_CHAT_ALLOWED_ORIGINS",
    ",".join(CORS_ALLOWED_ORIGINS),
)


# WebSocket rate limiting

CHAT_WS_MESSAGE_LIMIT = 60
CHAT_WS_MESSAGE_WINDOW = 60
