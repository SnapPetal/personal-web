package biz.thonbecker.personal.tankgame.domain;

import lombok.Data;

@Data
public class Tank {
    private String id;
    private String playerName;
    private double x;
    private double y;
    private double width = 40;
    private double height = 40;
    private int health = 100;
    private int maxHealth = 100;
    private String color;
    private String loadoutId;
    private boolean bot;
    private double rotation = -Math.PI / 2.0; // turret angle in radians
    private double hullRotation = -Math.PI / 2.0; // hull heading in radians
    private boolean alive = true;
    private int kills = 0;
    private int damageDealt = 0;
    private long lastShotTime = 0;
    private static final long SHOT_COOLDOWN_MS = 500; // 0.5 seconds between shots
    private static final double TURN_SPEED = 2.8; // radians per second
    private static final double FORWARD_SPEED = 180.0; // pixels per second
    private static final double REVERSE_SPEED = 117.0; // pixels per second

    public Tank(String id, String playerName, double x, double y, String color) {
        this(id, playerName, x, y, color, TankLoadout.STRIKER);
    }

    public Tank(String id, String playerName, double x, double y, String color, TankLoadout loadout) {
        this.id = id;
        this.playerName = playerName;
        this.x = x;
        this.y = y;
        this.color = color;
        this.loadoutId = loadout.getId();
    }

    public void move(PlayerInput input, double deltaTime) {
        if (!alive) return;

        if (input.isLeft()) {
            hullRotation -= TURN_SPEED * deltaTime;
        }
        if (input.isRight()) {
            hullRotation += TURN_SPEED * deltaTime;
        }

        double speed = 0.0;
        if (input.isUp()) {
            speed += FORWARD_SPEED;
        }
        if (input.isDown()) {
            speed -= REVERSE_SPEED;
        }

        if (speed != 0.0) {
            this.x += Math.cos(hullRotation) * speed * deltaTime;
            this.y += Math.sin(hullRotation) * speed * deltaTime;
        }
    }

    public void takeDamage(int damage, Tank attacker) {
        if (!alive) return;
        health -= damage;
        if (attacker != null) {
            attacker.addDamageDealt(damage);
        }
        if (health <= 0) {
            health = 0;
            alive = false;
        }
    }

    public void addDamageDealt(int damage) {
        this.damageDealt += damage;
    }

    public boolean canShoot() {
        return alive && System.currentTimeMillis() - lastShotTime >= SHOT_COOLDOWN_MS;
    }

    public void recordShot() {
        lastShotTime = System.currentTimeMillis();
    }

    public boolean collidesWith(Tank other) {
        return this.x < other.x + other.width
                && this.x + this.width > other.x
                && this.y < other.y + other.height
                && this.y + this.height > other.y;
    }

    public boolean collidesWith(Wall wall) {
        return this.x < wall.getX() + wall.getWidth()
                && this.x + this.width > wall.getX()
                && this.y < wall.getY() + wall.getHeight()
                && this.y + this.height > wall.getY();
    }

    public void addKill() {
        kills++;
    }
}
