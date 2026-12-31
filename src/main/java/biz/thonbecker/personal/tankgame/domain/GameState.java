package biz.thonbecker.personal.tankgame.domain;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import lombok.Data;

@Data
public class GameState {
    public static final int VISIBLE_WALL_CHUNK_RADIUS = 2;

    private String gameId;
    private Map<String, Tank> tanks = new ConcurrentHashMap<>();
    private List<Projectile> projectiles = new ArrayList<>();
    private GameStatus status = GameStatus.WAITING;
    private boolean openWorld = true;
    private int chunkSize = (int) OpenWorldChunkGenerator.CHUNK_SIZE;
    // Retained for backward-compatible snapshot fields; 0 indicates unbounded infinite space.
    private int mapWidth = 0;
    private int mapHeight = 0;
    private long createdAt;
    private String winnerId;
    private String winnerName;

    public GameState() {
        this.gameId = UUID.randomUUID().toString();
        this.createdAt = System.currentTimeMillis();
    }

    public List<Wall> getWalls() {
        return getVisibleWalls();
    }

    public List<Wall> getWallsNear(final double worldX, final double worldY, final int chunkRadius) {
        return OpenWorldChunkGenerator.wallsNear(worldX, worldY, chunkRadius);
    }

    public List<Wall> getVisibleWalls() {
        final var visitedChunks = new LinkedHashSet<Long>();
        final var visibleWalls = new ArrayList<Wall>();
        if (tanks.isEmpty()) {
            return OpenWorldChunkGenerator.wallsNear(0.0, 0.0, VISIBLE_WALL_CHUNK_RADIUS);
        }
        for (final var tank : tanks.values()) {
            final int centerChunkX = OpenWorldChunkGenerator.chunkCoord(tank.getX());
            final int centerChunkY = OpenWorldChunkGenerator.chunkCoord(tank.getY());
            for (int cx = centerChunkX - VISIBLE_WALL_CHUNK_RADIUS;
                    cx <= centerChunkX + VISIBLE_WALL_CHUNK_RADIUS;
                    cx++) {
                for (int cy = centerChunkY - VISIBLE_WALL_CHUNK_RADIUS;
                        cy <= centerChunkY + VISIBLE_WALL_CHUNK_RADIUS;
                        cy++) {
                    final long key = (((long) cx) << 32) ^ (cy & 0xFFFFFFFFL);
                    if (visitedChunks.add(key)) {
                        visibleWalls.addAll(OpenWorldChunkGenerator.wallsForChunk(cx, cy));
                    }
                }
            }
        }
        return visibleWalls;
    }

    public void addTank(Tank tank) {
        tanks.put(tank.getId(), tank);
        if (tanks.size() >= 2 && status == GameStatus.WAITING) {
            status = GameStatus.PLAYING;
        }
    }

    public void removeTank(String tankId) {
        tanks.remove(tankId);
    }

    public void addProjectile(Projectile projectile) {
        projectiles.add(projectile);
    }

    public int getAliveTankCount() {
        return (int) tanks.values().stream().filter(Tank::isAlive).count();
    }

    public Tank getWinningTank() {
        return tanks.values().stream().filter(Tank::isAlive).findFirst().orElse(null);
    }

    public void checkGameOver() {
        if (status != GameStatus.PLAYING) return;

        int aliveCount = getAliveTankCount();
        if (aliveCount <= 1) {
            status = GameStatus.FINISHED;
            Tank winner = getWinningTank();
            if (winner != null) {
                winnerId = winner.getId();
                winnerName = winner.getPlayerName();
            }
        }
    }

    public enum GameStatus {
        WAITING,
        PLAYING,
        FINISHED
    }
}
