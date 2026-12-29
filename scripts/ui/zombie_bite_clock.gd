extends RefCounted
## Render-only helpers. A timer may reach zero without HP changing (e.g. mint
## invulnerability); only the battlefield emits a contact, never this clock.
const CONTACT_MS := 126.0

static func happened(z: MintZombie, now: float, span := CONTACT_MS) -> bool:
	var age := now - z.visual_bite_at
	return age >= 0.0 and age < span

static func since(z: MintZombie, now: float) -> float:
	return maxf(0.0, now - z.visual_bite_at) if is_finite(z.visual_bite_at) else INF

static func remaining(z: MintZombie, now: float) -> float:
	return maxf(0.0, z.last_bite + z.bite_interval - now)

static func first(z: MintZombie) -> bool:
	if z.visual_bite_at != z.last_bite: return true
	return z.blocked != null and z.visual_bite_at < z.blocked.born

static func hand(z: MintZombie) -> int:
	return maxi(0, z.visual_bite_count - 1) % 2

static func phase(z: MintZombie, now: float) -> float:
	return clampf(1.0 - remaining(z, now) / z.bite_interval, 0.0, 1.0)
