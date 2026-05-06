import json
from datetime import datetime, time
from decimal import Decimal

from django.contrib.auth.hashers import check_password
from django.db import transaction

from django.db.models import F, Q, Sum
from django.http import HttpRequest, JsonResponse
from django.utils import timezone
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_http_methods

from .models import AppSetting, LoginActivity, PosUser, Product, Sale, SaleItem


def _json_body(request: HttpRequest):
    if not request.body:
        return {}
    return json.loads(request.body.decode("utf-8"))


def _decimal(value) -> Decimal:
    return Decimal(str(value or 0))


def _parse_datetime(value: str | None):
    if not value:
        return timezone.now()
    normalized = value.replace("Z", "+00:00")
    try:
        dt = datetime.fromisoformat(normalized)
    except ValueError:
        return timezone.now()
    if timezone.is_naive(dt):
        dt = timezone.make_aware(dt, timezone.get_current_timezone())
    return dt


def _product_to_dict(product: Product):
    return {
        "id": product.id,
        "name": product.name,
        "barcode": product.barcode,
        "price": float(product.price),
        "stock_quantity": product.stock_quantity,
        "category": product.category,
        "updated_at": product.synced_updated_at.isoformat(),
        "is_deleted": int(product.is_deleted),
    }


def _sale_to_dict(sale: Sale):
    return {
        "id": sale.id,
        "cashier_id": sale.cashier_id,
        "cashier_name": sale.cashier_name,
        "subtotal": float(sale.subtotal),
        "tax": float(sale.tax),
        "total": float(sale.total),
        "cash_received": float(sale.cash_received),
        "change_given": float(sale.change_given),
        "created_at": sale.sale_time.isoformat(),
        "sync_status": sale.sync_status,
        "items": [
            {
                "id": item.id,
                "sale_id": sale.id,
                "product_id": item.product_id,
                "product_name": item.product_name,
                "quantity": item.quantity,
                "unit_price": float(item.unit_price),
                "line_total": float(item.line_total),
            }
            for item in sale.items.all()
        ],
    }


def _client_ip(request: HttpRequest) -> str:
    forwarded = request.META.get("HTTP_X_FORWARDED_FOR", "")
    if forwarded:
        return forwarded.split(",")[0].strip()
    return request.META.get("REMOTE_ADDR", "")


@require_GET
def api_root(request: HttpRequest):
    return JsonResponse(
        {
            "name": "Lulu Supermarket POS API",
            "status": "ok",
            "endpoints": {
                "login": "/api/login/",
                "products": "/api/products/",
                "sync_sales": "/api/sync/sales/",
                "reports_daily": "/api/reports/daily/",
                "settings": "/api/settings/",
            },
        }
    )


@csrf_exempt
@require_http_methods(["POST", "OPTIONS"])
def login_view(request: HttpRequest):
    if request.method == "OPTIONS":
        return JsonResponse({}, status=204)
    payload = _json_body(request)
    username = str(payload.get("username", "")).strip()
    password = str(payload.get("password", "")).strip()
    if not username or not password:
        return JsonResponse({"detail": "Username and password are required."}, status=400)
    ip_address = _client_ip(request)
    user_agent = request.META.get("HTTP_USER_AGENT", "")
    try:
        user = PosUser.objects.get(username=username, is_active=True)
    except PosUser.DoesNotExist:
        LoginActivity.objects.create(
            username=username,
            success=False,
            ip_address=ip_address,
            user_agent=user_agent,
        )
        return JsonResponse({"detail": "Invalid username or password."}, status=401)
    if not check_password(password, user.password):
        LoginActivity.objects.create(
            user=user,
            username=username,
            role=user.role,
            success=False,
            ip_address=ip_address,
            user_agent=user_agent,
        )
        return JsonResponse({"detail": "Invalid username or password."}, status=401)
    user.last_login_at = timezone.now()
    user.save(update_fields=["last_login_at"])
    LoginActivity.objects.create(
        user=user,
        username=username,
        role=user.role,
        success=True,
        ip_address=ip_address,
        user_agent=user_agent,
    )
    return JsonResponse(
        {
            "id": user.id,
            "name": user.name,
            "username": user.username,
            "password": user.password,
            "role": user.role,
            "is_active": user.is_active,
            "last_login_at": user.last_login_at.isoformat() if user.last_login_at else None,
        }
    )


@csrf_exempt
@require_http_methods(["GET", "POST"])
def products_view(request: HttpRequest):
    if request.method == "GET":
        query = request.GET.get("query", "").strip()
        barcode = request.GET.get("barcode", "").strip()
        products = Product.objects.filter(is_deleted=False)
        if barcode:
            products = products.filter(barcode=barcode)
        elif query:
            products = products.filter(Q(name__icontains=query) | Q(barcode__icontains=query))
        products = products.order_by("name")[:500]
        return JsonResponse([_product_to_dict(product) for product in products], safe=False)

    payload = _json_body(request)
    product_id = str(payload.get("id", "")).strip()
    if not product_id:
        return JsonResponse({"detail": "Product id is required."}, status=400)
    product, _ = Product.objects.update_or_create(
        id=product_id,
        defaults={
            "name": payload.get("name", ""),
            "barcode": payload.get("barcode", ""),
            "price": _decimal(payload.get("price")),
            "stock_quantity": int(payload.get("stock_quantity", 0) or 0),
            "category": payload.get("category", "General"),
            "synced_updated_at": _parse_datetime(payload.get("updated_at")),
            "is_deleted": bool(payload.get("is_deleted", 0)),
        },
    )
    return JsonResponse(_product_to_dict(product), status=201)


@csrf_exempt
@require_http_methods(["GET", "POST"])
def settings_view(request: HttpRequest):
    if request.method == "GET":
        values = {setting.key: setting.value for setting in AppSetting.objects.all()}
        return JsonResponse(values)

    payload = _json_body(request)
    for key, value in payload.items():
        AppSetting.objects.update_or_create(key=key, defaults={"value": str(value)})
    values = {setting.key: setting.value for setting in AppSetting.objects.all()}
    return JsonResponse(values)


@csrf_exempt
@require_http_methods(["POST"])
def sync_sales_view(request: HttpRequest):
    payload = _json_body(request)
    if not isinstance(payload, list):
        return JsonResponse({"detail": "Expected a list of sales."}, status=400)

    saved_sales = []
    with transaction.atomic():
        for sale_payload in payload:
            sale, created = Sale.objects.get_or_create(
                id=sale_payload["id"],
                defaults={
                    "cashier_id": sale_payload.get("cashier_id", ""),
                    "cashier_name": sale_payload.get("cashier_name", ""),
                    "subtotal": _decimal(sale_payload.get("subtotal")),
                    "tax": _decimal(sale_payload.get("tax")),
                    "total": _decimal(sale_payload.get("total")),
                    "cash_received": _decimal(sale_payload.get("cash_received")),
                    "change_given": _decimal(sale_payload.get("change_given")),
                    "sale_time": _parse_datetime(sale_payload.get("created_at")),
                    "sync_status": "synced",
                },
            )
            if created:
                for item_payload in sale_payload.get("items", []):
                    SaleItem.objects.create(
                        id=item_payload["id"],
                        sale=sale,
                        product_id=item_payload.get("product_id", ""),
                        product_name=item_payload.get("product_name", ""),
                        quantity=int(item_payload.get("quantity", 0) or 0),
                        unit_price=_decimal(item_payload.get("unit_price")),
                        line_total=_decimal(item_payload.get("line_total")),
                    )
                    Product.objects.filter(id=item_payload.get("product_id")).update(
                        stock_quantity=F("stock_quantity") - int(item_payload.get("quantity", 0) or 0)
                    )
            saved_sales.append(sale.id)

    return JsonResponse({"saved_sales": saved_sales, "count": len(saved_sales)})


@require_GET
def daily_report_view(request: HttpRequest):
    date_text = request.GET.get("date")
    if date_text:
        report_date = datetime.fromisoformat(date_text).date()
    else:
        report_date = timezone.localdate()
    tz = timezone.get_current_timezone()
    start = timezone.make_aware(datetime.combine(report_date, time.min), tz)
    end = timezone.make_aware(datetime.combine(report_date, time.max), tz)

    sales = Sale.objects.filter(sale_time__range=(start, end)).prefetch_related("items")
    totals = sales.aggregate(
        revenue=Sum("total"),
        subtotal=Sum("subtotal"),
        tax=Sum("tax"),
    )
    top_products = (
        SaleItem.objects.filter(sale__sale_time__range=(start, end))
        .values("product_id", "product_name")
        .annotate(quantity_sold=Sum("quantity"), revenue=Sum("line_total"))
        .order_by("-quantity_sold")[:10]
    )

    return JsonResponse(
        {
            "date": report_date.isoformat(),
            "transactions": sales.count(),
            "subtotal": float(totals["subtotal"] or 0),
            "tax": float(totals["tax"] or 0),
            "revenue": float(totals["revenue"] or 0),
            "top_products": [
                {
                    "product_id": item["product_id"],
                    "product_name": item["product_name"],
                    "quantity_sold": item["quantity_sold"] or 0,
                    "revenue": float(item["revenue"] or 0),
                }
                for item in top_products
            ],
            "sales": [_sale_to_dict(sale) for sale in sales[:100]],
        }
    )
