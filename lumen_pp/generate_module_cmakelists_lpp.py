import os
from parse_objects import *
# List of module directories
modules = [
    "bits", "el-ph", "excitons", "interface", "plotting", "real_time", "LPP_modules", "dipoles",
    "electrons", "k-points", "qp",
    "symmetries"
]

template_file = "CMakeLists.txt.in"

with open(template_file, "r") as f:
    template_content = f.read()

root_dir = './'
# for subdir, _, files in os.walk(root_dir):
#     for file in files:
#         if file.endswith('.objects'):
#             root = f'{subdir}'
#             parsed = parse_object_file(f'{root}/.objects')
#             for cond, fs in parsed.items():
#                 if cond.__contains__('objs'):
#                     for f in fs:
#                         print(root+'/'+f.removesuffix('.o')+'.F90')
for module in modules:
    print(root_dir+module)
    for subdir, _, files in os.walk(root_dir+module):
        print(subdir, files)
        for file in files:
            if file.endswith('.objects'):
                root = f'{subdir}'
                parsed = parse_object_file(f'{root}/.objects')
                for cond, fs in parsed.items():
                    if cond.__contains__('objs'):
                        module_name = module.replace("/", "_").replace(".", "_")
                        destination = os.path.join("./", module, "CMakeLists.txt")
                        os.makedirs(os.path.dirname(destination), exist_ok=True)
                        with open(destination, "w") as f_out:
                            template_content = template_content.replace("@MODULE_NAME@", module_name)
                            replacement = "\n".join(parsed['objs'])
                            replacement = replacement.replace(".o", ".F90")
                            f_out.write(template_content.replace("@OBJS_MODULE@", replacement))          
                        print(f"Generated {destination}")