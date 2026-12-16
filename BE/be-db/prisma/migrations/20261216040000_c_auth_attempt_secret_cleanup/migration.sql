-- The pending credential is transferred to the Account credential on completion.
-- Retained registration history must not retain a second usable password hash.
ALTER TABLE "registration_attempt" ALTER COLUMN "password_hash" DROP NOT NULL;
