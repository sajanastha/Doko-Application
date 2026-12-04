"""Settings for running the test suite against an isolated in-memory database."""

from .settings import *  # noqa: F401,F403

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': ':memory:',
    }
}

# The marketplace migration has not been generated yet. Let Django create
# tables directly from the model during tests, without running makemigrations.
MIGRATION_MODULES = {'marketplace': None, 'orders': None}
