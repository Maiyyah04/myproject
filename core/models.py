from django.db import models
from django.utils import timezone


class TimeStampedModel(models.Model):
    created_at = models.DateTimeField(default=timezone.now)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        abstract = True


class PosUser(TimeStampedModel):
    class Role(models.TextChoices):
        ADMIN = "admin", "Admin"
        CASHIER = "cashier", "Cashier"

    id = models.CharField(primary_key=True, max_length=64)
    name = models.CharField(max_length=120)
    pin = models.CharField(max_length=12)
    role = models.CharField(max_length=20, choices=Role.choices, default=Role.CASHIER)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return f"{self.name} ({self.role})"


class Product(TimeStampedModel):
    id = models.CharField(primary_key=True, max_length=64)
    name = models.CharField(max_length=255)
    barcode = models.CharField(max_length=120, unique=True)
    price = models.DecimalField(max_digits=12, decimal_places=2)
    stock_quantity = models.IntegerField(default=0)
    category = models.CharField(max_length=120)
    synced_updated_at = models.DateTimeField(default=timezone.now)
    is_deleted = models.BooleanField(default=False)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return self.name


class Sale(TimeStampedModel):
    id = models.CharField(primary_key=True, max_length=64)
    cashier_id = models.CharField(max_length=64)
    cashier_name = models.CharField(max_length=120)
    subtotal = models.DecimalField(max_digits=12, decimal_places=2)
    tax = models.DecimalField(max_digits=12, decimal_places=2)
    total = models.DecimalField(max_digits=12, decimal_places=2)
    cash_received = models.DecimalField(max_digits=12, decimal_places=2)
    change_given = models.DecimalField(max_digits=12, decimal_places=2)
    sale_time = models.DateTimeField(default=timezone.now)
    sync_status = models.CharField(max_length=30, default="synced")

    class Meta:
        ordering = ["-sale_time"]

    def __str__(self):
        return f"Sale {self.id}"


class SaleItem(models.Model):
    id = models.CharField(primary_key=True, max_length=64)
    sale = models.ForeignKey(Sale, on_delete=models.PROTECT, related_name="items")
    product_id = models.CharField(max_length=64)
    product_name = models.CharField(max_length=255)
    quantity = models.PositiveIntegerField()
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    line_total = models.DecimalField(max_digits=12, decimal_places=2)

    class Meta:
        ordering = ["product_name"]

    def __str__(self):
        return f"{self.product_name} x {self.quantity}"


class AppSetting(models.Model):
    key = models.CharField(primary_key=True, max_length=120)
    value = models.TextField(blank=True, default="")

    class Meta:
        ordering = ["key"]

    def __str__(self):
        return self.key
