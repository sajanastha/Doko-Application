from django.core.validators import FileExtensionValidator
from django.db import migrations, models

import api.models


class Migration(migrations.Migration):
    dependencies = [
        ('api', '0003_userprofile_role_details'),
        ('api', '0003_userprofile_cover_image_userprofile_profile_picture'),
    ]

    operations = [
        migrations.AlterField(
            model_name='userprofile',
            name='cover_image',
            field=models.ImageField(
                blank=True,
                null=True,
                upload_to='profiles/covers/%Y/%m/',
                validators=[
                    FileExtensionValidator(['jpg', 'jpeg', 'png']),
                    api.models.validate_profile_image_size,
                ],
            ),
        ),
    ]
