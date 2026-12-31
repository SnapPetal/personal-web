package biz.thonbecker.personal.tankgame;

import static org.assertj.core.api.Assertions.assertThat;

import biz.thonbecker.personal.tankgame.domain.GameState;
import biz.thonbecker.personal.tankgame.domain.GameStateSnapshot;
import biz.thonbecker.personal.tankgame.domain.PlayerInput;
import biz.thonbecker.personal.tankgame.domain.Tank;
import biz.thonbecker.personal.tankgame.platform.service.TankGameRoomService;
import org.junit.jupiter.api.Test;

class TankGameRoomServiceTest {

    private final TankGameRoomService rooms = new TankGameRoomService();

    @Test
    void startsAWaitingGameWhenTheSecondTankJoins() {
        final var game = rooms.findOrCreateWaitingGame();
        rooms.joinGame(game.getGameId(), "Pilot One");
        assertThat(game.getStatus()).isEqualTo(GameState.GameStatus.WAITING);

        rooms.joinGame(game.getGameId(), "Pilot Two");
        assertThat(game.getStatus()).isEqualTo(GameState.GameStatus.PLAYING);
    }

    @Test
    void sanitizesInputAndIgnoresUnknownTanks() {
        final var game = rooms.createGame();
        final Tank tank = rooms.joinGame(game.getGameId(), "Pilot");
        final var input = new PlayerInput();
        input.setMouseX(Double.POSITIVE_INFINITY);
        input.setMouseY(-100);
        input.setShoot(true);

        rooms.updateInput(tank.getId(), input);
        final var stored = rooms.getInput(tank.getId());
        assertThat(stored.getMouseX()).isZero();
        assertThat(stored.getMouseY()).isEqualTo(-100.0);
        assertThat(stored.isShoot()).isTrue();

        rooms.updateInput("missing", input);
        assertThat(rooms.getInput("missing")).isNull();
    }

    @Test
    void streamsWallsAroundFarOpenWorldCoordinates() {
        final var game = rooms.createGame();
        final var tank = rooms.joinGame(game.getGameId(), "Explorer");
        tank.setX(-5000.0);
        tank.setY(4200.0);

        final var snapshot = GameStateSnapshot.from(game);
        assertThat(snapshot.walls()).isNotEmpty();
        assertThat(snapshot.walls()).anyMatch(wall -> wall.x() < -4000.0 && wall.y() > 3500.0);
    }

    @Test
    void snapshotContainsOnlyClientState() {
        final var game = rooms.createGame();
        rooms.joinGame(game.getGameId(), "Pilot");

        final var snapshot = GameStateSnapshot.from(game);
        assertThat(snapshot.tanks()).hasSize(1);
        assertThat(snapshot.tanks().values().iterator().next().playerName()).isEqualTo("Pilot");
        assertThat(snapshot.walls()).isNotEmpty();
    }
}
