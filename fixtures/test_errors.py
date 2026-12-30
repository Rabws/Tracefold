import pytest

@pytest.fixture
def resource():
    yield 42
    raise ValueError("close failed")

@pytest.fixture
def unavailable():
    raise ValueError("fixture unavailable")

def test_cleanup(resource):
    assert resource == 42

def test_setup(unavailable):
    pass

def test_value():
    assert 1 == 2
