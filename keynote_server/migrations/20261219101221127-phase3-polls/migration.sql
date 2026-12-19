BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "poll_votes" (
    "id" bigserial PRIMARY KEY,
    "pollId" bigint NOT NULL,
    "participantId" bigint NOT NULL,
    "optionIndex" bigint NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "poll_votes_unique_idx" ON "poll_votes" USING btree ("pollId", "participantId");

--
-- ACTION CREATE TABLE
--
CREATE TABLE "polls" (
    "id" bigserial PRIMARY KEY,
    "roomId" bigint NOT NULL,
    "question" text NOT NULL,
    "optionsJson" text NOT NULL,
    "isOpen" boolean NOT NULL DEFAULT true,
    "createdAt" timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX "polls_room_idx" ON "polls" USING btree ("roomId");

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "poll_votes"
    ADD CONSTRAINT "poll_votes_fk_0"
    FOREIGN KEY("pollId")
    REFERENCES "polls"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;
ALTER TABLE ONLY "poll_votes"
    ADD CONSTRAINT "poll_votes_fk_1"
    FOREIGN KEY("participantId")
    REFERENCES "participants"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;

--
-- ACTION CREATE FOREIGN KEY
--
ALTER TABLE ONLY "polls"
    ADD CONSTRAINT "polls_fk_0"
    FOREIGN KEY("roomId")
    REFERENCES "rooms"("id")
    ON DELETE CASCADE
    ON UPDATE NO ACTION;


--
-- MIGRATION VERSION FOR keynote
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('keynote', '20261219101221127-phase3-polls', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261219101221127-phase3-polls', "timestamp" = now();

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
