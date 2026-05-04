from django.db import migrations
from django.utils import timezone


def seed_initial_data(apps, schema_editor):
    PosUser = apps.get_model("core", "PosUser")
    AppSetting = apps.get_model("core", "AppSetting")
    Product = apps.get_model("core", "Product")

    PosUser.objects.update_or_create(
        id="admin-001",
        defaults={
            "name": "Admin",
            "username": "admin",
            "password": "admin123",
            "role": "admin",
            "is_active": True,
        },
    )
    PosUser.objects.update_or_create(
        id="cashier-001",
        defaults={
            "name": "Cashier Saleh",
            "username": "saleh",
            "password": "saleh123",
            "role": "cashier",
            "is_active": True,
        },
    )

    defaults = {
        "tax_rate": "0.18",
        "dark_mode": "false",
        "printer_name": "",
        "last_sync_at": "",
        "supermarket_name": "Lulu Supermarket",
        "supermarket_address": "Pwani Mchangani, Zanzibar",
        "supermarket_phone": "+255 716 607 080",
        "supermarket_tin": "TIN: ADD-YOUR-TIN",
        "supermarket_vrn": "VRN: ADD-YOUR-VRN",
        "terminal_name": "Terminal 01",
    }
    for key, value in defaults.items():
        AppSetting.objects.update_or_create(key=key, defaults={"value": value})

    now = timezone.now()
    sample_products = [
        {
            "id": "prod-001",
            "name": "Blue Band Margarine 500g",
            "barcode": "620100100001",
            "price": "4500.00",
            "stock_quantity": 120,
            "category": "Grocery",
        },
        {
            "id": "prod-002",
            "name": "Coca-Cola 350ml",
            "barcode": "620100100002",
            "price": "1200.00",
            "stock_quantity": 180,
            "category": "Beverages",
        },
        {
            "id": "prod-003",
            "name": "Sunlight Soap Bar",
            "barcode": "620100100003",
            "price": "1800.00",
            "stock_quantity": 95,
            "category": "Household",
        },
    ]
    for product in sample_products:
        Product.objects.update_or_create(
            id=product["id"],
            defaults={
                **product,
                "synced_updated_at": now,
                "is_deleted": False,
            },
        )


def remove_initial_data(apps, schema_editor):
    PosUser = apps.get_model("core", "PosUser")
    AppSetting = apps.get_model("core", "AppSetting")
    Product = apps.get_model("core", "Product")

    PosUser.objects.filter(id__in=["admin-001", "cashier-001"]).delete()
    AppSetting.objects.filter(
        key__in=[
            "tax_rate",
            "dark_mode",
            "printer_name",
            "last_sync_at",
            "supermarket_name",
            "supermarket_address",
            "supermarket_phone",
            "supermarket_tin",
            "supermarket_vrn",
            "terminal_name",
        ]
    ).delete()
    Product.objects.filter(id__in=["prod-001", "prod-002", "prod-003"]).delete()


class Migration(migrations.Migration):
    dependencies = [
        ("core", "0002_schema_changes"),
    ]

    operations = [
        migrations.RunPython(seed_initial_data, remove_initial_data),
    ]
