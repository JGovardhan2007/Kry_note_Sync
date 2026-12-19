BEGIN;

--
-- ACTION ALTER TABLE
--
ALTER TABLE "participants" ADD COLUMN "preferredLanguage" text NOT NULL DEFAULT 'en'::text;
ALTER TABLE "participants" ADD COLUMN "checkedInAt" timestamp without time zone;
--
-- ACTION ALTER TABLE
--
ALTER TABLE "rooms" ADD COLUMN "checkInToken" text;
ALTER TABLE "rooms" ADD COLUMN "checkInExpiresAt" timestamp without time zone;

--
-- MIGRATION VERSION FOR keynote
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('keynote', '20261219104304926-phase6-experimental', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219104304926-phase6-experimental', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
