import os
from parse_objects import *
# List of module directories
modules = [
    "acfdt", "allocations", "bse", "bz_ops", "collisions", "common", "communicate", "coulomb",
    "dipoles", "driver", "el-ph", "gpu_test", "gpu_test_mod", "hamiltonian", "interface",
    "interpolate", "io", "io_parallel", "io_serial", "linear_algebra", "main.f90", "matrices",
    "memory", "modules", "nloptics", "floptics", "output", "parallel", "parser", "pol_function", "qp",
    "qp_control", "real_time_control", "real_time_drivers", "real_time_hamiltonian",
    "real_time_initialize", "real_time_propagation", "sc", "setup", "stop_and_restart",
    "tddft", "timing", "tools", "wf_and_fft", "xc_functionals"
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
