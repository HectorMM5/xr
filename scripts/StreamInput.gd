class_name StreamInput
extends RefCounted

var udp = PacketPeerUDP.new()


func start(port: int) -> bool:
	var error = udp.bind(port, "0.0.0.0")

	if error != OK:
		push_error(
			"UDP bind failed: " + error_string(error)
		)
		return false

	print("Listening for UDP on port ", port)

	return true


func feed_frames(receiver: Callable):
	while udp.get_available_packet_count() > 0:
		var packet = udp.get_packet()

		if udp.get_packet_error() != OK:
			continue

		var message = packet.get_string_from_utf8()

		var dto = JSON.parse_string(message)

		if not dto is Dictionary:
			push_warning("Invalid UDP DTO")
			continue

		receiver.call(dto)


func stop():
	udp.close()
