import config


class FakeSSM:
    def __init__(self, values):
        self.values = values
        self.calls = 0
        self.fail = False

    def get_parameter(self, Name):
        self.calls += 1
        if self.fail:
            raise RuntimeError("unreachable")
        return {"Parameter": {"Value": self.values[Name.rsplit("/", 1)[1]]}}


def setup(monkeypatch, values):
    fake = FakeSSM(values)
    monkeypatch.setattr(config, "PARAM_PREFIX", "/plan-api/test")
    monkeypatch.setattr(config, "_client", fake)
    monkeypatch.setattr(config, "_cache", {})
    return fake


def test_without_prefix_uses_env(monkeypatch):
    monkeypatch.setattr(config, "PARAM_PREFIX", "")
    monkeypatch.setenv("ACCEPTING", "false")
    assert config.accepting() is False


def test_reads_parameter_store(monkeypatch):
    setup(monkeypatch, {"accepting": "false", "plans": "A,B"})
    assert config.accepting() is False
    assert config.plans() == ["A", "B"]


def test_value_is_cached(monkeypatch):
    fake = setup(monkeypatch, {"accepting": "true"})
    config.accepting()
    config.accepting()
    assert fake.calls == 1


def test_change_is_picked_up_after_ttl(monkeypatch):
    fake = setup(monkeypatch, {"accepting": "true"})
    monkeypatch.setattr(config, "TTL_SECONDS", 0)
    assert config.accepting() is True
    fake.values["accepting"] = "false"
    assert config.accepting() is False


def test_keeps_last_value_when_unreachable(monkeypatch):
    fake = setup(monkeypatch, {"accepting": "false"})
    monkeypatch.setattr(config, "TTL_SECONDS", 0)
    assert config.accepting() is False
    fake.fail = True
    assert config.accepting() is False
