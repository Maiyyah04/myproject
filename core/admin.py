from django.contrib import admin

from .models import AppSetting, LoginActivity, PosUser, Product, Sale, SaleItem


@admin.register(PosUser)
class PosUserAdmin(admin.ModelAdmin):
    list_display = ("name", "username", "role", "is_active", "last_login_at", "updated_at")
    list_filter = ("role", "is_active")
    search_fields = ("name", "username")


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = ("name", "barcode", "category", "price", "stock_quantity", "is_deleted")
    list_filter = ("category", "is_deleted")
    search_fields = ("name", "barcode")


class SaleItemInline(admin.TabularInline):
    model = SaleItem
    extra = 0
    can_delete = False


@admin.register(Sale)
class SaleAdmin(admin.ModelAdmin):
    list_display = ("id", "cashier_name", "total", "sale_time", "sync_status")
    list_filter = ("sync_status", "sale_time")
    search_fields = ("id", "cashier_name")
    inlines = [SaleItemInline]

    def has_delete_permission(self, request, obj=None):
        return False


@admin.register(AppSetting)
class AppSettingAdmin(admin.ModelAdmin):
    list_display = ("key", "value")


@admin.register(LoginActivity)
class LoginActivityAdmin(admin.ModelAdmin):
    list_display = ("username", "role", "success", "ip_address", "logged_in_at")
    list_filter = ("success", "role", "logged_in_at")
    search_fields = ("username", "ip_address")
