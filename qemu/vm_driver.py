import sys, os
import asyncio
import argparse
import aioconsole, aiofiles
from concurrent.futures import Executor, ThreadPoolExecutor

args_parser = argparse.ArgumentParser()

args_parser.add_argument("-s", help="path to qemu system", dest="system")
args_parser.add_argument("-v", help="volume to mount", dest="volume")

args = args_parser.parse_args(sys.argv[1:])

class VirutalMachine:
    _system: str
    _volume: str
    _status: str
    _process: asyncio.subprocess.Process

    def __init__(self, system: str, volume: str):
        self._system = system
        self._volume = volume
        self._status = 'off'
        self._process = None

    async def start(self):
        self._process = await asyncio.create_subprocess_exec(
            self._system,
            '-m', '2048', '-nographic', '-drive', 'file={volume},if=virtio'.format(
              volume = self._volume
            ), '-boot', 'a',
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
            stdin=asyncio.subprocess.PIPE,
        )

        print("Process started. PID: {}".format(self._process.pid))

        communication = Communication(
            stdout = self._process.stdout,
            stderr = self._process.stderr,
            stdin = self._process.stdin,
            output_dir="/var/folders/36/3klwpx1s5ng1w20rvvd61whw0000gn/T/"
        )

        await communication.start()

        # await self._process.stdout.readuntil(b'localhost login:')

        self._status = 'on'

    async def stop(self):
        if self._process is None:
            return

        self._process.terminate()

        await self._process.wait()

        self._status = 'off'

async def wait_for_key():
    key = await aioconsole.ainput("Press any key to continue...")

class Communication:

    _communicating: bool
    _stdout: asyncio.StreamReader
    _stderr: asyncio.StreamReader
    _stdin: asyncio.StreamWriter
    _output_dir: str

    def __init__(self,
                 stdout: asyncio.StreamReader,
                 stderr: asyncio.StreamReader,
                 stdin: asyncio.StreamWriter,
                 output_dir: str):
        self._stdout = stdout
        self._stderr = stderr
        self._stdin = stdin
        self._output_dir = output_dir

    async def start(self):
      await asyncio.gather(
        self._stream_process_output(os.path.join(self._output_dir, "qemu_stdout.out"), self._stdout),
        self._stream_process_output(os.path.join(self._output_dir, "qemu_stderr.out"), self._stderr)
      )

    async def _stream_process_output(self, output_file: str, reader: asyncio.StreamReader):
      async with aiofiles.open(output_file, mode='wb') as output:
        line = b''
        carriage = False

        while True:
            chunk = await reader.read(1024)

            if not chunk:
                break

            await output.write(chunk)
            await output.flush()

            for byte in chunk:
                if byte == 10:
                    # await write_line(line + b'\n')
                    line = b''
                    carriage = False
                elif byte == 13:
                    carriage = True
                elif carriage:
                    line = bytes([byte])
                    carriage = False
                else:
                    line += bytes([byte])

                    if (line.find(b'localhost login:') >= 0):
                        self._stdin.write(b'root\n')

                        break

async def main():
    # executor = ThreadPoolExecutor()
    # stdout_writer = NonBlockingWriter(sys.stdout, executor)

    vm = VirutalMachine(
        system=args.system,
        volume=args.volume,
    )

    try:
      print("Starting")

      await vm.start()
      # await wait_for_key()
    finally:
        print("Stopping")
        await vm.stop()

if __name__ == '__main__':
    loop = asyncio.get_event_loop()
    loop.run_until_complete(main())
    loop.close()
