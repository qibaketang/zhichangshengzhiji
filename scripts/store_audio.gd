extends RefCounted

# Short store and street cues generated in memory. Playback shares the player's effects setting.
const HZ=22050

static func cue(notes:Array,duration:float) -> AudioStreamWAV:
	var samples=PackedByteArray()
	var count=ceili(duration*HZ)
	samples.resize(count*2)
	for i in count:
		var t=float(i)/HZ
		var sum=0.0
		for n in notes:
			var age=t-n[0]
			if age<0 or age>=n[2]: continue
			var phase=age*n[1]*TAU
			var envelope=minf(1.0,age*250)*exp(-4*age/n[2])*minf(1,(n[2]-age)*180)
			sum+=(sin(phase)+.22*sin(phase*2.01)+.08*sin(phase*3.03))*envelope*n[3]
		samples.encode_s16(i*2,roundi(clampf(sum,-1,1)*31400))
	var audio=AudioStreamWAV.new()
	audio.mix_rate=HZ
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.data=samples
	return audio

static func effects() -> Dictionary:
	return {
		"door":cue([[0,987.77,.46,.48],[.125,739.99,.53,.43]],.66),
		"scan":cue([[0,1397,.095,.44],[.024,1760,.061,.18]],.105),
		"dispatch":cue([[0,392,.19,.45],[.065,587.33,.23,.42],[.16,784,.3,.36]],.47),
		"signature":cue([[0,659.25,.28,.45],[.105,987.77,.3,.37],[.11,1318.51,.38,.14]],.5),
		"supply":cue([[0,261.63,.13,.43],[.071,196,.17,.27],[.12,392,.16,.25]],.29),
		"market_sale":cue([[0,523.25,.14,.36],[.062,783.99,.24,.37],[.145,1046.5,.24,.32]],.404),
		"paid":cue([[0,784,.22,.37],[.065,988,.27,.4],[.13,1175,.38,.48],[.14,2349,.17,.105]],.52)
	}
