-- New D11 test registrations only. No conversion of historical actions.
CREATE TABLE "registration_evidence" (
  "account_id" UUID PRIMARY KEY REFERENCES "account" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
  "registration_id" UUID NOT NULL UNIQUE REFERENCES "registration_attempt" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);
