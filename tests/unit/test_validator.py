import pytest

from validator import mask, validate_application

PLANS = ["Light", "Standard", "Premium"]
VALID = {
    "plan": "Standard",
    "name": "山田 太郎",
    "email": "taro@example.com",
    "phone": "090-1234-5678",
    "postal_code": "100-0001",
}


def test_valid_application_has_no_errors():
    assert validate_application(VALID, PLANS) == {}


def test_postal_code_without_hyphen_is_ok():
    assert validate_application({**VALID, "postal_code": "1000001"}, PLANS) == {}


@pytest.mark.parametrize(
    "field, value",
    [
        ("name", ""),
        ("name", "あ" * 51),
        ("email", "not-an-email"),
        ("phone", "12345"),
        ("phone", "1901234567"),
        ("postal_code", "1000"),
        ("plan", "Gold"),
    ],
)
def test_invalid_field_is_reported(field, value):
    errors = validate_application({**VALID, field: value}, PLANS)
    assert field in errors


def test_missing_fields_are_all_reported():
    errors = validate_application({}, PLANS)
    assert set(errors) == {"name", "email", "phone", "postal_code", "plan"}


def test_mask_hides_personal_data():
    assert mask("taro@example.com") == "ta" + "*" * 14
    assert mask("a") == "*"
