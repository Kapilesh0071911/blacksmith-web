# Run on your Intel Windows PC alongside Lohar's Forge 3D (Godot 4.8):
#   pip install openvino numpy
#   python ai/openvino_smith_ai.py

import json
import socket
import numpy as np
import openvino as ov
from openvino.runtime import opset13 as ops


def build_openvino_smith_model():
    inp = ops.parameter([1, 8], np.float32, name="telemetry")

    w1 = ops.constant(np.array([
        [-0.4,  0.9, -0.3,  0.2,  0.8,  0.7,  1.2, -0.5],
        [ 0.5, -0.2,  1.4,  0.1, -0.1, -0.1, -0.3,  0.2],
        [-0.3,  0.4, -0.2,  0.0,  0.5,  0.4,  0.9, -0.6],
        [ 0.8, -0.7,  0.1, -0.4,  0.3,  0.2,  0.6,  0.1],
    ], dtype=np.float32).T)
    b1 = ops.constant(np.array([-0.3, 0.2, 0.1, 0.0], dtype=np.float32))

    logits = ops.add(ops.matmul(inp, w1, False, False), b1)
    out = ops.sigmoid(logits, name="predictions")

    model = ov.Model([out], [inp], "LoharsForge_IntelSmithAI")
    core = ov.Core()
    devices = core.available_devices
    target_device = "NPU" if "NPU" in devices else "CPU"
    print(f"[Intel OpenVINO] Available devices: {devices} | Compiling on: {target_device}")
    compiled = core.compile_model(model, target_device)
    return compiled, target_device


if __name__ == "__main__":
    compiled_model, active_device = build_openvino_smith_model()
    infer_request = compiled_model.create_infer_request()

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("127.0.0.1", 8765))
    print("[Intel OpenVINO] Smith AI listening on UDP 127.0.0.1:8765")

    while True:
        data, addr = sock.recvfrom(1024)
        payload = json.loads(data.decode("utf-8"))
        x = np.array([payload["features"]], dtype=np.float32)
        res = infer_request.infer({0: x})
        preds = list(res.values())[0][0].tolist()
        reply = json.dumps({
            "device": f"Intel OpenVINO ({active_device})",
            "crack_risk": round(preds[0], 3),
            "hrc_potential": round(25.0 + preds[1] * 41.0, 1),
            "coach_code": int(np.argmax(preds))
        })
        sock.sendto(reply.encode("utf-8"), addr)
