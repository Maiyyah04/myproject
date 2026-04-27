from django.urls import path

from .views import api_root, daily_report_view, login_view, products_view, settings_view, sync_sales_view

urlpatterns = [
    path("", api_root, name="api-root"),
    path("login/", login_view, name="api-login"),
    path("products/", products_view, name="api-products"),
    path("settings/", settings_view, name="api-settings"),
    path("sync/sales/", sync_sales_view, name="api-sync-sales"),
    path("reports/daily/", daily_report_view, name="api-reports-daily"),
]
