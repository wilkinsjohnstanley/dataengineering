# Practice Exercise: Users & Addresses DAO

## Overview

Build a Python DAO layer using PyMongo that manages a `users` collection and an `addresses` collection, demonstrating both **referenced** and **embedded** document patterns.

## Data Model

### `addresses` collection (referenced lookup)
Standalone documents that multiple users can point to.

```javascript
{
  _id: ObjectId,
  street: String,
  city: String,
  state: String,
  zip: String
}
```

### `users` collection
References an address via `address_id`. Embeds `preferences` inline.

```javascript
{
  _id: ObjectId,
  name: String,
  email: String,
  address_id: ObjectId,        // reference → addresses._id
  preferences: {                // embedded subdocument
    theme: String,              // "light" | "dark"
    language: String,           // e.g. "en", "es"
    notifications: {
      email: Boolean,
      sms: Boolean
    },
    timezone: String
  }
}
```

### Relationship
- **One-to-many:** one address can belong to many users (e.g., roommates, family members).
- **Embedded preferences:** each user owns their own preferences — never shared, never queried independently.

## Model Classes

Use these as a starting point. They're plain Python classes with `to_dict` / `from_dict` helpers to translate between MongoDB documents and Python objects — your DAO methods should accept/return these instead of raw dicts.

```python
from bson import ObjectId


class Preferences:
    def __init__(self, theme="light", language="en",
                 notifications=None, timezone="America/New_York"):
        self.theme = theme
        self.language = language
        self.notifications = notifications or {"email": True, "sms": False}
        self.timezone = timezone

    def to_dict(self):
        return {
            "theme": self.theme,
            "language": self.language,
            "notifications": self.notifications,
            "timezone": self.timezone,
        }

    @classmethod
    def from_dict(cls, data):
        if not data:
            return cls()
        return cls(
            theme=data.get("theme", "light"),
            language=data.get("language", "en"),
            notifications=data.get("notifications"),
            timezone=data.get("timezone", "America/New_York"),
        )


class Address:
    def __init__(self, street, city, state, zip_code, _id=None):
        self._id = _id
        self.street = street
        self.city = city
        self.state = state
        self.zip = zip_code

    def to_dict(self):
        doc = {
            "street": self.street,
            "city": self.city,
            "state": self.state,
            "zip": self.zip,
        }
        if self._id:
            doc["_id"] = self._id
        return doc

    @classmethod
    def from_dict(cls, data):
        return cls(
            _id=data.get("_id"),
            street=data["street"],
            city=data["city"],
            state=data["state"],
            zip_code=data["zip"],
        )


class User:
    def __init__(self, name, email, address_id=None,
                 preferences=None, _id=None):
        self._id = _id
        self.name = name
        self.email = email
        self.address_id = address_id            # ObjectId reference
        self.preferences = preferences or Preferences()

    def to_dict(self):
        doc = {
            "name": self.name,
            "email": self.email,
            "address_id": self.address_id,
            "preferences": self.preferences.to_dict(),
        }
        if self._id:
            doc["_id"] = self._id
        return doc

    @classmethod
    def from_dict(cls, data):
        return cls(
            _id=data.get("_id"),
            name=data["name"],
            email=data["email"],
            address_id=data.get("address_id"),
            preferences=Preferences.from_dict(data.get("preferences")),
        )
```

### Why bother with model classes?
- **Separation of concerns:** the DAO deals with Mongo, the model deals with the domain.
- **Autocomplete + type safety:** `user.email` is easier to get right than `doc["email"]`.
- **Defaults live in one place:** `Preferences()` gives you sensible values for free.

## Requirements

### AddressDAO
- [ ] `create(street, city, state, zip)`
- [ ] `find_by_id(address_id)`
- [ ] `find_all()`
- [ ] `update(address_id, **fields)`
- [ ] `delete(address_id)`

### UserDAO
- [ ] `create(name, email, address_id, preferences)`
- [ ] `find_by_id(user_id)`
- [ ] `update(user_id, **fields)`
- [ ] `update_preferences(user_id, **prefs)`
- [ ] `delete(user_id)`
- [ ] `get_with_address(user_id)`

## Hints

- Use `bson.ObjectId` when querying by `_id` — string IDs won't match.
- **Partial updates with `**kwargs`:** have your `update` methods accept `**fields` and build the `$set` document from whatever was passed in. If nothing was passed, skip the call entirely rather than issuing an empty update.
- **Calling with dict or object unpacking:** callers can pass individual keyword arguments, unpack a dict with `**`, or unpack a model's dict form the same way. This is why accepting `**kwargs` is flexible — any of those calling styles just work.
- **Embedded partial updates use dot notation.** In `update_preferences`, translate each kwarg into a dotted key (like `preferences.theme`) so only those fields get touched. Setting `preferences` directly to a new object would wipe out every other preference field.
- `$lookup` returns an **array** in the `as` field — use `$unwind` when you expect exactly one match.
- Think about where validation should live — the DAO, or a layer above it?