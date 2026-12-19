BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "mic_requests" (
    "id" bigserial PRIMARY KEY,
    "roomId" bigint NOT NULL,
    "participantId" bigint NOT NULL,
    "nickname" text NOT NULL,
    "topic" text,
    "status" text NOT NULL,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "mic_requests_room_idx" ON "mic_requests" USING btree ("roomId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "mic_requests"
    ADD CONSTRAINT "mic_requests_fk_0"
    FOREIGN KEY("roomId")
    REFERENCES "rooms"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "mic_requests"
    ADD CONSTRAINT "mic_requests_fk_1"
    FOREIGN KEY("participantId")
    REFERENCES "participants"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR keynote
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('keynote', '20261219102705327-phase4-mic-queue', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219102705327-phase4-mic-queue', "timestamp" = now();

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
