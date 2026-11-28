extends Node

func lerpf_dt(from: float, to: float, rate: float, delta: float) -> float:
	return lerpf(from, to, 1.0 - exp(-rate * delta))

func lerp_dt(from: Variant, to: Variant, rate: float, delta: float) -> Variant:
	return from.lerp(to, 1.0 - exp(-rate * delta))

func lerp_angle_dt(from: float, to: float, rate: float, delta: float) -> float:
	return lerp_angle(from, to, 1.0 - exp(-rate * delta))
