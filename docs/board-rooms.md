# Board Rooms

A board room is a place where two or more businesses discuss and negotiate a deal, in writing and live on video.

## Who can do what

| | |
|---|---|
| **Open a room** | Anyone with a business account (`/board-rooms/new`). A room can be linked to one of the business's own deals (`?deal=`); only the deal's owner (or the Unite team) can do that. |
| **Open rooms** | Listed at `/board-rooms` and on the deal's dashboard. Anyone signed in with a business account asks to join with a short note; the owner lets them in or declines. |
| **Invite only** | Not listed. The owner invites people by e-mail (they must already have a COLLABIZ business account). |
| **One-on-one** | Not listed. Holds two people: the owner and one invited person. For exclusive talks between, for example, an investor and a startup. |
| **Confidential** | Each person agrees to the confidentiality statement before coming in. The agreement is recorded with its time and shown next to their name. |
| **After signing** | On an executed agreement (Contracts), either party presses **Open board room**. One private, confidential room is made per agreement, with both businesses' owners and admins in it. |

## In the room

- **Discussion**: messages, stored encrypted (`v1:` field encryption) and seen only by members. The page checks for new messages every 8 seconds.
- **Proposals**: a message marked as a proposal. Another member accepts or declines it; its author can withdraw it. Each answer is written in the room and the author is notified.
- **Go live**: any member starts a 60-minute U meet meeting with every member as an attendee; everyone is notified. While it runs, the room shows **Join the live discussion**.
- **Owner**: lets in or declines requests, invites, removes members, closes the room. A closed room keeps its discussion to read, but takes no messages or calls.
- **Members** can leave. A removed member cannot ask to join again.

Investor rooms carry a notice: COLLABIZ provides the room only, and does not arrange or advise on investments.

## Code

- API: `apps/api/src/modules/board-rooms/board-rooms.controller.ts`; tables `board_rooms`, `board_room_members`, `board_room_messages` (migration 0088).
- Shared labels and schemas: `packages/types/src/board-rooms.ts`.
- Web: `/board-rooms` (public list), `/board-rooms/[id]` (room), `/board-rooms/new`, `/board-rooms/mine`; links in the site header, home hero, footer, the app menu (My deals → Board Rooms), the deal dashboard ("Board room" section) and executed agreements.
- Tests: API `apps/api/test/board-rooms.e2e.ts`; browser suite "Board Rooms".
