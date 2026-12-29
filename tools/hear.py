# what a listener would write down for each file: python3 tools/hear.py a.ogg b.ogg   (Whisper, offline)
import sherpa_onnx,subprocess,sys,numpy as np
W='/home/claude/tts/sherpa-onnx-whisper-base.en/base.en-'
r=sherpa_onnx.OfflineRecognizer.from_whisper(encoder=W+'encoder.int8.onnx',decoder=W+'decoder.int8.onnx',tokens=W+'tokens.txt',num_threads=4)
for p in sys.argv[1:]:
    x=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,np.float32); s=r.create_stream(); s.accept_waveform(16000,np.pad(x,(3000,8000))); r.decode_stream(s); print('%-34s %.2fs  %s'%(p.split('/')[-1],len(x)/16000,s.result.text))
