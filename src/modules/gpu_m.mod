V34 :0x24 gpu_m
11 mod_gpu.f90 S624 0
01/13/2025  19:16:21
use devxlib_environment public 0 direct
use devxlib_memcpy public 0 direct
use blas95_m public 0 indirect
use iso_c_binding public 0 direct
use devxlib_cublas public 0 direct
use devxlib_linalg public 0 direct
use cusolverdn_y public 0 direct
use iso_fortran_env private
use parallel_m private
use devxlib_async private
enduse
B 525 iso_c_binding c_loc
B 526 iso_c_binding c_funloc
B 527 iso_c_binding c_associated
B 528 iso_c_binding c_f_pointer
B 529 iso_c_binding c_f_procpointer
B 608 iso_c_binding c_sizeof
D 58 26 655 8 654 7
D 67 26 658 8 657 7
D 112 23 6 1 11 113 0 0 0 0 0
 0 113 11 11 113 113
D 115 23 6 1 11 113 0 0 0 0 0
 0 113 11 11 113 113
D 118 23 6 1 11 113 0 0 0 0 0
 0 113 11 11 113 113
D 121 23 6 1 11 113 0 0 0 0 0
 0 113 11 11 113 113
D 124 23 6 1 11 114 0 0 0 0 0
 0 114 11 11 114 114
D 127 23 6 1 11 114 0 0 0 0 0
 0 114 11 11 114 114
D 12560 26 30211 1212 30210 3
D 12566 23 6 1 11 18432 0 0 0 0 0
 0 18432 11 11 18432 18432
D 12569 20 13
D 12571 23 12569 1 11 18432 0 0 0 0 0
 0 18432 11 11 18432 18432
D 12600 26 30239 960 30238 7
D 12642 22 7
D 12644 22 7
D 12646 22 7
D 12648 22 7
D 12650 22 7
D 12652 22 7
D 12657 26 30279 1176 30278 7
D 12675 26 30299 2280 30298 7
D 12696 26 30322 304 30321 7
D 12714 22 7
D 12716 22 7
D 12887 20 13357
D 12889 20 13686
S 624 24 0 0 0 9 1 0 5012 10005 0 A 0 0 0 0 B 0 9 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 9 0 0 0 0 0 0 gpu_m
S 630 23 0 0 0 9 752 624 5097 4 0 A 0 0 0 0 B 400000 16 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 devxlib_async2stream
S 633 23 0 0 0 6 30174 624 5142 4 0 A 0 0 0 0 B 400000 31 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 myid
S 634 23 0 0 0 9 30180 624 5147 4 0 A 0 0 0 0 B 400000 31 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 host_name
S 635 23 0 0 0 9 30416 624 5157 4 0 A 0 0 0 0 B 400000 31 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 par_com_host
S 637 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 4 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 638 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 639 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 8 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
R 654 25 7 iso_c_binding c_ptr
R 655 5 8 iso_c_binding val c_ptr
R 657 25 10 iso_c_binding c_funptr
R 658 5 11 iso_c_binding val c_funptr
R 692 6 45 iso_c_binding c_null_ptr$ac
R 694 6 47 iso_c_binding c_null_funptr$ac
R 695 26 48 iso_c_binding ==
R 697 26 50 iso_c_binding !=
R 752 14 21 devxlib_async devxlib_async2stream
S 758 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 -1 -1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 763 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 4 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 764 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
R 786 7 22 iso_fortran_env integer_kinds$ac
R 788 7 24 iso_fortran_env logical_kinds$ac
R 790 7 26 iso_fortran_env real_kinds$ac
S 799 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 17 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 803 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 23 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 16428 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 256 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 16437 3 0 0 0 18 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 18
S 16438 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 16 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 30157 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 100 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 30158 3 0 0 0 22 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 161752 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 20 1 20
R 30174 6 14 parallel_m myid
R 30180 6 20 parallel_m host_name
R 30210 25 50 parallel_m cpu_stru
R 30211 5 51 parallel_m n_chains cpu_stru
R 30212 5 52 parallel_m cpu cpu_stru
R 30213 5 53 parallel_m role cpu_stru
R 30214 5 54 parallel_m cpu_string cpu_stru
R 30215 5 55 parallel_m role_string cpu_stru
R 30216 5 56 parallel_m long_description cpu_stru
R 30217 5 57 parallel_m short_description cpu_stru
R 30218 5 58 parallel_m ncpu_lin_algebra_inv cpu_stru
R 30219 5 59 parallel_m ncpu_lin_algebra_diago cpu_stru
R 30238 25 78 parallel_m pp_indexes
R 30239 5 79 parallel_m element_1d pp_indexes
R 30241 5 81 parallel_m element_1d$sd pp_indexes
R 30242 5 82 parallel_m element_1d$p pp_indexes
R 30243 5 83 parallel_m element_1d$o pp_indexes
R 30245 5 85 parallel_m element_2d pp_indexes
R 30248 5 88 parallel_m element_2d$sd pp_indexes
R 30249 5 89 parallel_m element_2d$p pp_indexes
R 30250 5 90 parallel_m element_2d$o pp_indexes
R 30252 5 92 parallel_m n_of_elements pp_indexes
R 30254 5 94 parallel_m n_of_elements$sd pp_indexes
R 30255 5 95 parallel_m n_of_elements$p pp_indexes
R 30256 5 96 parallel_m n_of_elements$o pp_indexes
R 30258 5 98 parallel_m weight_1d pp_indexes
R 30260 5 100 parallel_m weight_1d$sd pp_indexes
R 30261 5 101 parallel_m weight_1d$p pp_indexes
R 30262 5 102 parallel_m weight_1d$o pp_indexes
R 30264 5 104 parallel_m first_of_1d pp_indexes
R 30266 5 106 parallel_m first_of_1d$sd pp_indexes
R 30267 5 107 parallel_m first_of_1d$p pp_indexes
R 30268 5 108 parallel_m first_of_1d$o pp_indexes
R 30270 5 110 parallel_m last_of_1d pp_indexes
R 30272 5 112 parallel_m last_of_1d$sd pp_indexes
R 30273 5 113 parallel_m last_of_1d$p pp_indexes
R 30274 5 114 parallel_m last_of_1d$o pp_indexes
R 30278 25 118 parallel_m par_scheme
R 30279 5 119 parallel_m comm_i par_scheme
R 30280 5 120 parallel_m comm_a2a par_scheme
R 30281 5 121 parallel_m ind par_scheme
R 30282 5 122 parallel_m id par_scheme
R 30283 5 123 parallel_m d par_scheme
R 30284 5 124 parallel_m n_ser par_scheme
R 30285 5 125 parallel_m n_par par_scheme
R 30286 5 126 parallel_m consecutive par_scheme
R 30287 5 127 parallel_m table par_scheme
R 30289 5 129 parallel_m table$sd par_scheme
R 30290 5 130 parallel_m table$p par_scheme
R 30291 5 131 parallel_m table$o par_scheme
R 30298 25 138 parallel_m park_str
R 30299 5 139 parallel_m com_ibz_index park_str
R 30300 5 140 parallel_m com_ibz_a2a park_str
R 30301 5 141 parallel_m ind_ibz park_str
R 30302 5 142 parallel_m ind_bz park_str
R 30303 5 143 parallel_m ibz_index park_str
R 30305 5 145 parallel_m ibz_index$sd park_str
R 30306 5 146 parallel_m ibz_index$p park_str
R 30307 5 147 parallel_m ibz_index$o park_str
R 30309 5 149 parallel_m bz_index park_str
R 30311 5 151 parallel_m bz_index$sd park_str
R 30312 5 152 parallel_m bz_index$p park_str
R 30313 5 153 parallel_m bz_index$o park_str
R 30315 5 155 parallel_m nibz park_str
R 30316 5 156 parallel_m nbz park_str
R 30317 5 157 parallel_m comm_world park_str
R 30321 25 161 parallel_m snd_rcv_geometry
R 30322 5 162 parallel_m snd_to_id snd_rcv_geometry
R 30324 5 164 parallel_m snd_to_id$sd snd_rcv_geometry
R 30325 5 165 parallel_m snd_to_id$p snd_rcv_geometry
R 30326 5 166 parallel_m snd_to_id$o snd_rcv_geometry
R 30328 5 168 parallel_m rcv_from_id snd_rcv_geometry
R 30330 5 170 parallel_m rcv_from_id$sd snd_rcv_geometry
R 30331 5 171 parallel_m rcv_from_id$p snd_rcv_geometry
R 30332 5 172 parallel_m rcv_from_id$o snd_rcv_geometry
R 30416 6 256 parallel_m par_com_host
S 30634 6 4 0 0 6 30645 624 168194 80000c 0 A 0 0 0 0 B 0 37 0 0 0 0 0 0 0 0 0 0 30666 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_test_dim
S 30636 16 0 0 0 18 1 624 168207 4 400000 A 0 0 0 0 B 0 42 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_gpu
S 30637 16 0 0 0 18 1 624 168216 4 400000 A 0 0 0 0 B 0 47 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_cuda
S 30638 16 0 0 0 18 1 624 168226 4 400000 A 0 0 0 0 B 0 52 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_hip
S 30639 16 0 0 0 18 1 624 168235 4 400000 A 0 0 0 0 B 0 57 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_mklgpu
S 30640 16 0 0 0 18 1 624 168247 4 400000 A 0 0 0 0 B 0 63 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_cuf
S 30641 16 0 0 0 18 1 624 168256 4 400000 A 0 0 0 0 B 0 68 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_openacc
S 30642 16 0 0 0 18 1 624 168269 4 400000 A 0 0 0 0 B 0 73 0 0 0 0 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_ompgpu
S 30644 6 4 0 0 12887 30646 624 168282 80000c 0 A 0 0 0 0 B 0 76 0 0 0 0 0 0 0 0 0 0 30667 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_str
S 30645 6 4 0 0 18 30648 624 168290 80000c 0 A 0 0 0 0 B 0 78 0 0 0 4 0 0 0 0 0 0 30666 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 have_gpu_devices
S 30646 6 4 0 0 12889 1 624 168307 80000c 0 A 0 0 0 0 B 0 79 0 0 0 16 0 0 0 0 0 0 30667 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_visible_devices
S 30647 6 4 0 0 6 30655 624 168327 4 0 A 0 0 0 0 B 0 80 0 0 0 0 0 0 0 0 0 0 30668 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_subscription
S 30648 6 4 0 0 18 1 624 168344 80000c 0 A 0 0 0 0 B 0 82 0 0 0 8 0 0 0 0 0 0 30666 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_linalg_init
S 30649 16 1 0 0 6 1 624 168360 4 400000 A 0 0 0 0 B 0 96 0 0 0 0 0 0 8 17 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 stream_kind
S 30650 6 4 0 0 7 30651 624 168372 4 0 A 0 0 0 0 B 0 98 0 0 0 0 0 0 0 0 0 0 30669 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 stream_default
S 30651 6 4 0 0 7 30652 624 168387 4 0 A 0 0 0 0 B 0 99 0 0 0 8 0 0 0 0 0 0 30669 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 stream_h2d
S 30652 6 4 0 0 7 30653 624 168398 4 0 A 0 0 0 0 B 0 100 0 0 0 16 0 0 0 0 0 0 30669 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 stream_d2h
S 30653 6 4 0 0 7 1 624 168409 4 0 A 0 0 0 0 B 0 101 0 0 0 24 0 0 0 0 0 0 30669 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 stream_d
S 30654 16 1 0 0 6 1 624 168418 4 400000 A 0 0 0 0 B 0 109 0 0 0 0 0 0 4 13 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 async_kind
S 30655 6 4 0 0 6 30656 624 168429 4 0 A 0 0 0 0 B 0 111 0 0 0 4 0 0 0 0 0 0 30668 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 async_default
S 30656 6 4 0 0 6 30657 624 168443 4 0 A 0 0 0 0 B 0 112 0 0 0 8 0 0 0 0 0 0 30668 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 async_h2d
S 30657 6 4 0 0 6 30658 624 168453 4 0 A 0 0 0 0 B 0 113 0 0 0 12 0 0 0 0 0 0 30668 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 async_d2h
S 30658 6 4 0 0 6 1 624 168463 4 0 A 0 0 0 0 B 0 114 0 0 0 16 0 0 0 0 0 0 30668 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 async_d
S 30659 27 0 0 0 9 30670 624 168471 0 8000000 A 0 0 0 0 B 0 126 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_setup
S 30660 27 0 0 0 9 30672 624 168481 0 8000000 A 0 0 0 0 B 0 128 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_linalg_setup
S 30661 27 0 0 0 9 30674 624 168498 0 8000000 A 0 0 0 0 B 0 129 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_getstat
S 30662 27 0 0 0 9 30677 624 168510 0 8000000 A 0 0 0 0 B 0 130 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_devsync
S 30663 27 0 0 0 9 30680 624 168522 0 8000000 A 0 0 0 0 B 0 131 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 624 0 0 0 0 gpu_getdevice
S 30666 11 0 0 0 9 30587 624 168810 40800000 805000 A 0 0 0 0 B 0 151 0 0 0 12 0 0 30634 30648 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 _gpu_m$8
S 30667 11 0 0 0 9 30666 624 168819 40800000 805000 A 0 0 0 0 B 0 151 0 0 0 272 0 0 30644 30646 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 _gpu_m$9
S 30668 11 0 0 0 9 30667 624 168828 40800000 805000 A 0 0 0 0 B 0 151 0 0 0 20 0 0 30647 30658 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 _gpu_m$0
S 30669 11 0 0 0 9 30668 624 168837 40800000 805000 A 0 0 0 0 B 0 151 0 0 0 32 0 0 30650 30653 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 _gpu_m$2
S 30670 23 5 0 0 0 30671 624 168471 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 gpu_setup
S 30671 14 5 0 0 0 1 30670 168471 0 400000 A 0 0 0 0 B 0 0 0 0 0 0 0 12268 0 0 0 0 0 0 0 0 0 0 0 0 0 153 0 624 0 0 0 0 gpu_setup gpu_setup 
F 30671 0
S 30672 23 5 0 0 0 30673 624 168481 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 gpu_linalg_setup
S 30673 14 5 0 0 0 1 30672 168481 0 400000 A 0 0 0 0 B 0 0 0 0 0 0 0 12269 0 0 0 0 0 0 0 0 0 0 0 0 0 290 0 624 0 0 0 0 gpu_linalg_setup gpu_linalg_setup 
F 30673 0
S 30674 23 5 0 0 9 30676 624 168498 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 gpu_getstat
S 30675 1 3 0 0 6 1 30674 5926 4 1003000 A 0 0 0 0 B 0 302 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 ierr
S 30676 14 5 0 0 6 1 30674 168498 4 1400000 A 0 0 0 0 B 0 0 0 0 0 0 0 12270 0 0 0 30675 0 0 0 0 0 0 0 0 0 302 0 624 0 0 0 0 gpu_getstat gpu_getstat ierr
F 30676 0
S 30677 23 5 0 0 9 30679 624 168510 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 gpu_devsync
S 30678 1 3 0 0 6 1 30677 5926 4 1003000 A 0 0 0 0 B 0 317 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 ierr
S 30679 14 5 0 0 6 1 30677 168510 4 1400000 A 0 0 0 0 B 0 0 0 0 0 0 0 12271 0 0 0 30678 0 0 0 0 0 0 0 0 0 317 0 624 0 0 0 0 gpu_devsync gpu_devsync ierr
F 30679 0
S 30680 23 5 0 0 9 30683 624 168522 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 gpu_getdevice
S 30681 1 3 0 0 6 1 30680 168846 4 3000 A 0 0 0 0 B 0 330 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 i_dev
S 30682 1 3 0 0 6 1 30680 5926 4 1003000 A 0 0 0 0 B 0 330 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 ierr
S 30683 14 5 0 0 6 1 30680 168522 4 1400000 A 0 0 0 0 B 0 0 0 0 0 0 0 12272 1 0 0 30682 0 0 0 0 0 0 0 0 0 330 0 624 0 0 0 0 gpu_getdevice gpu_getdevice ierr
F 30683 1 30681
A 13 2 0 0 0 6 637 0 0 0 13 0 0 0 0 0 0 0 0 0 0 0
A 15 2 0 0 0 6 638 0 0 0 15 0 0 0 0 0 0 0 0 0 0 0
A 17 2 0 0 0 6 639 0 0 0 17 0 0 0 0 0 0 0 0 0 0 0
A 68 1 0 0 0 58 692 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 71 1 0 0 0 67 694 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 80 2 0 0 0 6 758 0 0 0 80 0 0 0 0 0 0 0 0 0 0 0
A 113 2 0 0 0 7 763 0 0 0 113 0 0 0 0 0 0 0 0 0 0 0
A 114 2 0 0 0 7 764 0 0 0 114 0 0 0 0 0 0 0 0 0 0 0
A 120 1 0 1 0 112 786 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 126 1 0 1 0 118 788 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 130 1 0 3 0 124 790 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 7889 2 0 0 5897 7 799 0 0 0 7889 0 0 0 0 0 0 0 0 0 0 0
A 7924 2 0 0 5909 7 803 0 0 0 7924 0 0 0 0 0 0 0 0 0 0 0
A 13342 2 0 0 13147 18 16437 0 0 0 13342 0 0 0 0 0 0 0 0 0 0 0
A 13357 2 0 0 12805 6 16438 0 0 0 13357 0 0 0 0 0 0 0 0 0 0 0
A 13686 2 0 0 13231 6 16428 0 0 0 13686 0 0 0 0 0 0 0 0 0 0 0
A 18432 2 0 0 18306 7 30157 0 0 0 18432 0 0 0 0 0 0 0 0 0 0 0
A 18667 2 0 0 18196 22 30158 0 0 0 18667 0 0 0 0 0 0 0 0 0 0 0
Z
J 133 1 1
V 68 58 7 0
S 0 58 0 0 0
A 0 6 0 0 1 2 0
J 134 1 1
V 71 67 7 0
S 0 67 0 0 0
A 0 6 0 0 1 2 0
J 69 1 1
V 120 112 7 0
R 0 115 0 0
A 0 6 0 0 1 3 1
A 0 6 0 0 1 15 1
A 0 6 0 0 1 13 1
A 0 6 0 0 1 17 0
J 71 1 1
V 126 118 7 0
R 0 121 0 0
A 0 6 0 0 1 3 1
A 0 6 0 0 1 15 1
A 0 6 0 0 1 13 1
A 0 6 0 0 1 17 0
J 73 1 1
V 130 124 7 0
R 0 127 0 0
A 0 6 0 0 1 13 1
A 0 6 0 0 1 17 0
T 30210 12560 0 3 0 0
A 30211 6 0 0 1 3 1
R 30212 12566 0 1
A 0 6 0 18432 1 3 0
R 30213 12571 0 1
A 0 22 0 18432 1 18667 0
A 30214 22 0 0 1 18667 1
A 30215 22 0 0 1 18667 1
A 30216 22 0 0 1 18667 1
A 30217 22 0 0 1 18667 1
A 30218 6 0 0 1 80 1
A 30219 6 0 0 1 80 0
T 30238 12600 0 0 0 0
A 30242 7 12642 0 1 2 1
A 30241 7 0 7889 1 10 1
A 30249 7 12644 0 1 2 1
A 30248 7 0 7924 1 10 1
A 30255 7 12646 0 1 2 1
A 30254 7 0 7889 1 10 1
A 30261 7 12648 0 1 2 1
A 30260 7 0 7889 1 10 1
A 30267 7 12650 0 1 2 1
A 30266 7 0 7889 1 10 1
A 30273 7 12652 0 1 2 1
A 30272 7 0 7889 1 10 0
T 30278 12657 0 3 0 0
T 30281 12600 0 3 0 0
A 30242 7 12642 0 1 2 1
A 30241 7 0 7889 1 10 1
A 30249 7 12644 0 1 2 1
A 30248 7 0 7924 1 10 1
A 30255 7 12646 0 1 2 1
A 30254 7 0 7889 1 10 1
A 30261 7 12648 0 1 2 1
A 30260 7 0 7889 1 10 1
A 30267 7 12650 0 1 2 1
A 30266 7 0 7889 1 10 1
A 30273 7 12652 0 1 2 1
A 30272 7 0 7889 1 10 0
T 30298 12675 0 3 0 0
T 30301 12600 0 3 0 1
A 30242 7 12642 0 1 2 1
A 30241 7 0 7889 1 10 1
A 30249 7 12644 0 1 2 1
A 30248 7 0 7924 1 10 1
A 30255 7 12646 0 1 2 1
A 30254 7 0 7889 1 10 1
A 30261 7 12648 0 1 2 1
A 30260 7 0 7889 1 10 1
A 30267 7 12650 0 1 2 1
A 30266 7 0 7889 1 10 1
A 30273 7 12652 0 1 2 1
A 30272 7 0 7889 1 10 0
T 30302 12600 0 3 0 0
A 30242 7 12642 0 1 2 1
A 30241 7 0 7889 1 10 1
A 30249 7 12644 0 1 2 1
A 30248 7 0 7924 1 10 1
A 30255 7 12646 0 1 2 1
A 30254 7 0 7889 1 10 1
A 30261 7 12648 0 1 2 1
A 30260 7 0 7889 1 10 1
A 30267 7 12650 0 1 2 1
A 30266 7 0 7889 1 10 1
A 30273 7 12652 0 1 2 1
A 30272 7 0 7889 1 10 0
T 30321 12696 0 0 0 0
A 30325 7 12714 0 1 2 1
A 30324 7 0 7889 1 10 1
A 30331 7 12716 0 1 2 1
A 30330 7 0 7889 1 10 0
Z
