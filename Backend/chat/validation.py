from .models import CHAT_MESSAGE_MAX_LENGTH


def normalize_message_content(value):
    """Return clean message text or raise ValueError with a safe message."""

    if not isinstance(value, str):
        raise ValueError('Message content must be text.')

    content = value.strip()
    if not content:
        raise ValueError('Message content cannot be empty.')

    if len(content) > CHAT_MESSAGE_MAX_LENGTH:
        raise ValueError(
            f'Message content must be at most '
            f'{CHAT_MESSAGE_MAX_LENGTH} characters.'
        )

    return content
