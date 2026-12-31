package biz.thonbecker.personal.tankgame.domain;

import java.util.ArrayList;
import java.util.List;

/**
 * Deterministically generates collidable cover (bunkers and concrete barriers)
 * for any chunk in the infinite open-world map.
 */
public final class OpenWorldChunkGenerator {
    public static final double CHUNK_SIZE = 512.0;

    private static final double BUNKER_SIZE = 96.0;
    private static final double BARRIER_LENGTH = 140.0;
    private static final double BARRIER_THICKNESS = 24.0;
    private static final double MARGIN = 64.0;

    private OpenWorldChunkGenerator() {}

    public static int chunkCoord(final double worldCoord) {
        return (int) Math.floor(worldCoord / CHUNK_SIZE);
    }

    public static List<Wall> wallsForChunk(final int chunkX, final int chunkY) {
        final var originX = chunkX * CHUNK_SIZE;
        final var originY = chunkY * CHUNK_SIZE;

        // Chunk (0, 0) is the central spawn clearing with spaced cover near its edges.
        if (chunkX == 0 && chunkY == 0) {
            return List.of(
                    new Wall(originX + 48.0, originY + 48.0, BARRIER_LENGTH, BARRIER_THICKNESS),
                    new Wall(
                            originX + CHUNK_SIZE - 48.0 - BARRIER_LENGTH,
                            originY + CHUNK_SIZE - 48.0 - BARRIER_THICKNESS,
                            BARRIER_LENGTH,
                            BARRIER_THICKNESS));
        }

        final var walls = new ArrayList<Wall>(2);
        final long seed = mixSeed(chunkX, chunkY);
        final int layout = Math.floorMod(seed, 5);

        final double offsetX = MARGIN + fraction(seed, 8) * (CHUNK_SIZE - 2.0 * MARGIN - BARRIER_LENGTH);
        final double offsetY = MARGIN + fraction(seed, 16) * (CHUNK_SIZE - 2.0 * MARGIN - BARRIER_LENGTH);

        switch (layout) {
            case 0 -> walls.add(new Wall(originX + offsetX, originY + offsetY, BUNKER_SIZE, BUNKER_SIZE));
            case 1 -> walls.add(new Wall(originX + offsetX, originY + offsetY, BARRIER_LENGTH, BARRIER_THICKNESS));
            case 2 -> walls.add(new Wall(originX + offsetX, originY + offsetY, BARRIER_THICKNESS, BARRIER_LENGTH));
            case 3 -> {
                walls.add(new Wall(originX + 72.0, originY + 72.0, BUNKER_SIZE, BUNKER_SIZE));
                walls.add(new Wall(originX + 296.0, originY + 360.0, BARRIER_LENGTH, BARRIER_THICKNESS));
            }
            default -> {
                walls.add(new Wall(originX + 80.0, originY + 340.0, BARRIER_LENGTH, BARRIER_THICKNESS));
                walls.add(new Wall(originX + 360.0, originY + 80.0, BARRIER_THICKNESS, BARRIER_LENGTH));
            }
        }
        return walls;
    }

    public static List<Wall> wallsNear(final double worldX, final double worldY, final int chunkRadius) {
        final int centerChunkX = chunkCoord(worldX);
        final int centerChunkY = chunkCoord(worldY);
        final var walls = new ArrayList<Wall>();
        for (int cx = centerChunkX - chunkRadius; cx <= centerChunkX + chunkRadius; cx++) {
            for (int cy = centerChunkY - chunkRadius; cy <= centerChunkY + chunkRadius; cy++) {
                walls.addAll(wallsForChunk(cx, cy));
            }
        }
        return walls;
    }

    private static long mixSeed(final int chunkX, final int chunkY) {
        long z = (chunkX * 0x9E3779B97F4A7C15L) ^ (chunkY * 0xBF58476D1CE4E5B9L) ^ 0x94D049BB133111EBL;
        z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9L;
        z = (z ^ (z >>> 27)) * 0x94D049BB133111EBL;
        return z ^ (z >>> 31);
    }

    private static double fraction(final long seed, final int shift) {
        final long bits = (seed >>> shift) & 0xFFFFL;
        return bits / 65535.0;
    }
}
