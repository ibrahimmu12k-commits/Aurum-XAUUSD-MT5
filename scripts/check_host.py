import subprocess
import tempfile
from scripts.host import build

SCENARIOS="""flat symbol date_gate slippage volume_cap daily_cap low_margin not_tester wrong_period bad_cap netting preexisting signal_time
invalidation calendar screen limits budget partial_long partial_short freeze
misaligned calc_error spread delay duplicate rejection broken_stop partial_fill
lost_ack late_fill foreign transaction tamper kill_retry bad_tick gap timeout stop_gap""".split()

def run():
    with tempfile.TemporaryDirectory(dir='.') as d:
        subprocess.run([build(d,sanitize=True,vectors=True)],check=True)
        print('AurumCheck fixture and corruption detection PASS')
        host=build(d,sanitize=True)
        for case in SCENARIOS:
            subprocess.run([host,case],check=True)
            print(case,'PASS')
    print(len(SCENARIOS),'host checks passed')

if __name__=='__main__':
    run()
