import base64
hex_data = "C77B1FF26AEFCA1DC86053C0A68E553E25338D25"
print(base64.b64encode(bytes.fromhex(hex_data)).decode('utf-8'))
