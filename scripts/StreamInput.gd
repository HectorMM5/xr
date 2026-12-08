class_name StreamInput
extends RefCounted

var udp = PacketPeerUDP.new()

var capture_frequency: float = 120.0
var start_time: int = -1
var last_timestamp: float = -1.0


func start(port: int) -> bool:
	var error = udp.bind(port, "0.0.0.0")

	if error != OK:
		push_error(
			"UDP bind failed: " + error_string(error)
		)
		return false

	start_time = -1
	last_timestamp = -1.0

	print("Listening for UDP on port ", port)

	return true


func feed_frames(receiver: Callable):
	var packets: Array[Dictionary] = []

	while udp.get_available_packet_count() > 0:
		var packet = udp.get_packet()

		if udp.get_packet_error() != OK:
			continue

		var message = packet.get_string_from_utf8()
		var dto = JSON.parse_string(message)

		if not dto is Dictionary:
			push_warning("Invalid UDP DTO")
			continue

		packets.append(dto)

	if packets.is_empty():
		return

	var now = Time.get_ticks_usec()
	var interval = 1.0 / capture_frequency

	if start_time == -1:
		start_time = now - int(
			(packets.size() - 1) * interval * 1000000.0
		)

	var latest_timestamp = (
		now - start_time
	) / 1000000.0

	var first_timestamp = latest_timestamp - (
		(packets.size() - 1) * interval
	)

	first_timestamp = maxf(
		first_timestamp,
		last_timestamp + interval
	) if last_timestamp >= 0.0 else 0.0

	for i in range(packets.size()):
		var timestamp = first_timestamp + i * interval

		receiver.call(packets[i], timestamp)

		last_timestamp = timestamp


func stop():
	udp.close()
