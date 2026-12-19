BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "participants" (
    "id" bigserial PRIMARY KEY,
    "roomId" bigint NOT NULL,
    "nickname" text NOT NULL,
    "sessionToken" text NOT NULL,
    "role" text NOT NULL,
    "joinedAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "participants_room_idx" ON "participants" USING btree ("roomId");
CREATE UNIQUE INDEX "participants_token_idx" ON "participants" USING btree ("sessionToken");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "rooms" (
    "id" bigserial PRIMARY KEY,
    "joinCode" text NOT NULL,
    "title" text NOT NULL,
    "state" text NOT NULL DEFAULT 'waiting'::text,
    "hostToken" text NOT NULL,
    "activeSceneId" bigint,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "endedAt" timestamp without time zone
);

-- Indexes
CREATE INDEX "rooms_join_code_idx" ON "rooms" USING btree ("joinCode");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "participants"
    ADD CONSTRAINT "participants_fk_0"
    FOREIGN KEY("roomId")
    REFERENCES "rooms"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR keynote
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('keynote', '20261219094948670-phase1-rooms-participants', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219094948670-phase1-rooms-participants', "timestamp" = now();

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
