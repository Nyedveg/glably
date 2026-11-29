class_name HandPose
extends RefCounted
## Where a hand is and how it is turned, relative to the body.

## x = right, y = up, z = forward, in metres.
var offset: Vector3 = Vector3.ZERO
## Pitch (up), yaw (left) and roll in degrees.
var angles: Vector3 = Vector3.ZERO


static func make(pose_offset: Vector3, pose_angles: Vector3) -> HandPose:
	var pose: HandPose = HandPose.new()
	pose.offset = pose_offset
	pose.angles = pose_angles
	return pose


## Returns the pose between this and another one.
func blend(other: HandPose, weight: float) -> HandPose:
	return HandPose.make(offset.lerp(other.offset, weight), angles.lerp(other.angles, weight))
