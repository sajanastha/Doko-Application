from django.db import migrations, models
from django.core.validators import FileExtensionValidator

import api.models


FIELDS = [
    ('farm_name', "varchar(255) DEFAULT '' NOT NULL"),
    ('products_produced', "text DEFAULT '' NOT NULL"),
    ('product_categories', "text DEFAULT '' NOT NULL"),
    ('farmer_description', "text DEFAULT '' NOT NULL"),
    ('farmer_image', 'varchar(100) NULL'),
    ('products_interested', "text DEFAULT '' NOT NULL"),
    ('business_description', "text DEFAULT '' NOT NULL"),
    ('business_image', 'varchar(100) NULL'),
]

ADD_SQL = [
    f'ALTER TABLE "api_userprofile" ADD COLUMN "{name}" {definition}'
    for name, definition in FIELDS
]

DROP_SQL = [
    f'ALTER TABLE "api_userprofile" DROP COLUMN "{name}"'
    for name, _ in FIELDS
]

STATE_OPERATIONS = [
    migrations.AddField(
        model_name='userprofile',
        name='farm_name',
        field=models.CharField(blank=True, max_length=255),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='products_produced',
        field=models.TextField(blank=True),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='product_categories',
        field=models.TextField(blank=True),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='farmer_description',
        field=models.TextField(blank=True),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='farmer_image',
        field=models.ImageField(
            blank=True,
            null=True,
            upload_to='profiles/farmers/%Y/%m/',
            validators=[
                FileExtensionValidator(['jpg', 'jpeg', 'png']),
                api.models.validate_profile_image_size,
            ],
        ),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='products_interested',
        field=models.TextField(blank=True),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='business_description',
        field=models.TextField(blank=True),
    ),
    migrations.AddField(
        model_name='userprofile',
        name='business_image',
        field=models.ImageField(
            blank=True,
            null=True,
            upload_to='profiles/businesses/%Y/%m/',
            validators=[
                FileExtensionValidator(['jpg', 'jpeg', 'png']),
                api.models.validate_profile_image_size,
            ],
        ),
    ),
]


class Migration(migrations.Migration):

    dependencies = [
        ('api', '0002_userprofile_address_userprofile_business_type_and_more'),
    ]

    operations = [
        migrations.RunSQL(
            sql=ADD_SQL,
            reverse_sql=DROP_SQL,
            state_operations=STATE_OPERATIONS,
        ),
    ]
