V34 :0x24 alloc
13 mod_ALLOC.f90 S624 0
01/06/2025  16:30:15
use descriptors private
use parallel_m private
use iso_fortran_env private
use iso_c_binding private
use dipoles private
enduse
D 58 23 6 1 15 14 1 1 0 0 1
 11 13 11 11 13 18
D 61 23 6 1 11 61 0 0 0 0 0
 0 61 11 11 61 61
D 64 23 6 1 11 61 0 0 0 0 0
 0 61 11 11 61 61
D 67 23 6 1 11 61 0 0 0 0 0
 0 61 11 11 61 61
D 70 23 6 1 11 61 0 0 0 0 0
 0 61 11 11 61 61
D 73 23 6 1 11 62 0 0 0 0 0
 0 62 11 11 62 62
D 76 23 6 1 11 62 0 0 0 0 0
 0 62 11 11 62 62
D 1738 26 6668 8 6667 7
D 1747 26 6671 8 6670 7
D 4583 26 14560 1212 14559 3
D 4589 23 6 1 11 5255 0 0 0 0 0
 0 5255 11 11 5255 5255
D 4592 20 39
D 4594 23 4592 1 11 5255 0 0 0 0 0
 0 5255 11 11 5255 5255
D 4623 26 14588 960 14587 7
D 4665 22 7
D 4667 22 7
D 4669 22 7
D 4671 22 7
D 4673 22 7
D 4675 22 7
D 4680 26 14628 1176 14627 7
D 4698 26 14648 2280 14647 7
D 4719 26 14671 304 14670 7
D 4737 22 7
D 4739 22 7
D 12994 26 30704 47704 30703 7
D 13224 26 30995 320 30994 7
D 13254 23 6 1 19075 19074 1 1 0 0 1
 11 19073 11 11 19073 19078
S 624 24 0 0 0 9 1 0 5012 10005 0 A 0 0 0 0 B 0 8 0 0 0 0 0 0 0 0 0 0 43 0 0 0 0 0 0 0 0 8 0 0 0 0 0 0 alloc
S 625 14 5 0 0 0 1 624 5018 0 0 A 1000000 0 0 0 B 0 25 0 0 0 0 0 1 2 0 0 0 0 0 0 0 0 0 0 0 0 25 0 624 0 0 0 0 dipole_alloc_elemental dipole_alloc_elemental 
F 625 2 626 627
S 626 1 3 0 0 30 1 625 5041 2004 42000 A 0 0 0 0 B 0 25 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 what
S 627 7 3 0 0 58 1 625 5046 a0002004 10002000 A 0 0 0 0 B 0 25 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 d
S 629 6 1 0 0 7 1 625 5054 40800006 2000 A 0 0 0 0 B 0 27 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_1
S 630 6 1 0 0 7 1 625 5060 40800006 2000 A 0 0 0 0 B 0 27 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_2
S 631 6 1 0 0 7 1 625 5066 40800006 2000 A 0 0 0 0 B 0 27 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_3
S 633 6 1 0 0 7 1 625 5072 40800006 2000 A 0 0 0 0 B 0 27 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_e_17
S 636 14 5 0 0 0 1 624 5092 0 0 A 1000000 0 0 0 B 0 30 0 0 0 0 0 3 2 0 0 0 0 0 0 0 0 0 0 0 0 30 0 624 0 0 0 0 dipole_alloc_global dipole_alloc_global 
F 636 2 637 638
S 637 1 3 3 0 13224 1 636 5046 80002004 2000 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 d
S 638 1 3 0 0 6 1 636 5112 80002004 2000 A 0 0 0 0 B 0 30 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 nk
S 642 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 8 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 644 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 -1 -1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 645 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 650 3 0 0 0 6 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 4 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 6
S 651 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 4 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 652 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
R 674 7 22 iso_fortran_env integer_kinds$ac
R 676 7 24 iso_fortran_env logical_kinds$ac
R 678 7 26 iso_fortran_env real_kinds$ac
R 6667 25 7 iso_c_binding c_ptr
R 6668 5 8 iso_c_binding val c_ptr
R 6670 25 10 iso_c_binding c_funptr
R 6671 5 11 iso_c_binding val c_funptr
R 6705 6 45 iso_c_binding c_null_ptr$ac
R 6707 6 47 iso_c_binding c_null_funptr$ac
R 6708 26 48 iso_c_binding ==
R 6710 26 50 iso_c_binding !=
S 14502 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 100 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 14503 3 0 0 0 22 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 60196 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 20 1 20
S 14506 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 17 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
S 14507 3 0 0 0 7 1 1 0 0 0 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 23 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 7
R 14559 25 50 parallel_m cpu_stru
R 14560 5 51 parallel_m n_chains cpu_stru
R 14561 5 52 parallel_m cpu cpu_stru
R 14562 5 53 parallel_m role cpu_stru
R 14563 5 54 parallel_m cpu_string cpu_stru
R 14564 5 55 parallel_m role_string cpu_stru
R 14565 5 56 parallel_m long_description cpu_stru
R 14566 5 57 parallel_m short_description cpu_stru
R 14567 5 58 parallel_m ncpu_lin_algebra_inv cpu_stru
R 14568 5 59 parallel_m ncpu_lin_algebra_diago cpu_stru
R 14587 25 78 parallel_m pp_indexes
R 14588 5 79 parallel_m element_1d pp_indexes
R 14590 5 81 parallel_m element_1d$sd pp_indexes
R 14591 5 82 parallel_m element_1d$p pp_indexes
R 14592 5 83 parallel_m element_1d$o pp_indexes
R 14594 5 85 parallel_m element_2d pp_indexes
R 14597 5 88 parallel_m element_2d$sd pp_indexes
R 14598 5 89 parallel_m element_2d$p pp_indexes
R 14599 5 90 parallel_m element_2d$o pp_indexes
R 14601 5 92 parallel_m n_of_elements pp_indexes
R 14603 5 94 parallel_m n_of_elements$sd pp_indexes
R 14604 5 95 parallel_m n_of_elements$p pp_indexes
R 14605 5 96 parallel_m n_of_elements$o pp_indexes
R 14607 5 98 parallel_m weight_1d pp_indexes
R 14609 5 100 parallel_m weight_1d$sd pp_indexes
R 14610 5 101 parallel_m weight_1d$p pp_indexes
R 14611 5 102 parallel_m weight_1d$o pp_indexes
R 14613 5 104 parallel_m first_of_1d pp_indexes
R 14615 5 106 parallel_m first_of_1d$sd pp_indexes
R 14616 5 107 parallel_m first_of_1d$p pp_indexes
R 14617 5 108 parallel_m first_of_1d$o pp_indexes
R 14619 5 110 parallel_m last_of_1d pp_indexes
R 14621 5 112 parallel_m last_of_1d$sd pp_indexes
R 14622 5 113 parallel_m last_of_1d$p pp_indexes
R 14623 5 114 parallel_m last_of_1d$o pp_indexes
R 14627 25 118 parallel_m par_scheme
R 14628 5 119 parallel_m comm_i par_scheme
R 14629 5 120 parallel_m comm_a2a par_scheme
R 14630 5 121 parallel_m ind par_scheme
R 14631 5 122 parallel_m id par_scheme
R 14632 5 123 parallel_m d par_scheme
R 14633 5 124 parallel_m n_ser par_scheme
R 14634 5 125 parallel_m n_par par_scheme
R 14635 5 126 parallel_m consecutive par_scheme
R 14636 5 127 parallel_m table par_scheme
R 14638 5 129 parallel_m table$sd par_scheme
R 14639 5 130 parallel_m table$p par_scheme
R 14640 5 131 parallel_m table$o par_scheme
R 14647 25 138 parallel_m park_str
R 14648 5 139 parallel_m com_ibz_index park_str
R 14649 5 140 parallel_m com_ibz_a2a park_str
R 14650 5 141 parallel_m ind_ibz park_str
R 14651 5 142 parallel_m ind_bz park_str
R 14652 5 143 parallel_m ibz_index park_str
R 14654 5 145 parallel_m ibz_index$sd park_str
R 14655 5 146 parallel_m ibz_index$p park_str
R 14656 5 147 parallel_m ibz_index$o park_str
R 14658 5 149 parallel_m bz_index park_str
R 14660 5 151 parallel_m bz_index$sd park_str
R 14661 5 152 parallel_m bz_index$p park_str
R 14662 5 153 parallel_m bz_index$o park_str
R 14664 5 155 parallel_m nibz park_str
R 14665 5 156 parallel_m nbz park_str
R 14666 5 157 parallel_m comm_world park_str
R 14670 25 161 parallel_m snd_rcv_geometry
R 14671 5 162 parallel_m snd_to_id snd_rcv_geometry
R 14673 5 164 parallel_m snd_to_id$sd snd_rcv_geometry
R 14674 5 165 parallel_m snd_to_id$p snd_rcv_geometry
R 14675 5 166 parallel_m snd_to_id$o snd_rcv_geometry
R 14677 5 168 parallel_m rcv_from_id snd_rcv_geometry
R 14679 5 170 parallel_m rcv_from_id$sd snd_rcv_geometry
R 14680 5 171 parallel_m rcv_from_id$p snd_rcv_geometry
R 14681 5 172 parallel_m rcv_from_id$o snd_rcv_geometry
R 30703 25 6 descriptors io_desc
R 30704 5 7 descriptors n io_desc
R 30705 5 8 descriptors size io_desc
R 30706 5 9 descriptors check io_desc
R 30707 5 10 descriptors ops io_desc
R 30708 5 11 descriptors str io_desc
R 30709 5 12 descriptors term io_desc
R 30710 5 13 descriptors kind io_desc
R 30711 5 14 descriptors ival io_desc
R 30712 5 15 descriptors rval io_desc
R 30713 5 16 descriptors dval io_desc
R 30714 5 17 descriptors cval io_desc
R 30715 5 18 descriptors sval io_desc
R 30716 5 19 descriptors lval io_desc
R 30994 25 119 dipoles dipole_t
R 30995 5 120 dipoles iq dipole_t
R 30996 5 121 dipoles ib dipole_t
R 30997 5 122 dipoles ib_lim dipole_t
R 30998 5 123 dipoles db_ib dipole_t
R 30999 5 124 dipoles db_ib_lim dipole_t
R 31000 5 125 dipoles ng dipole_t
R 31001 5 126 dipoles ehe dipole_t
R 31002 5 127 dipoles q0 dipole_t
R 31003 5 128 dipoles energy_treshold dipole_t
R 31004 5 129 dipoles energy_treshold_vv dipole_t
R 31005 5 130 dipoles v_eff dipole_t
R 31006 5 131 dipoles vnl_included dipole_t
R 31007 5 132 dipoles bands_ordered dipole_t
R 31008 5 133 dipoles force_v_g_space dipole_t
R 31009 5 134 dipoles approach dipole_t
R 31010 5 135 dipoles computed dipole_t
S 31023 14 5 0 0 0 1 624 170632 0 0 A 1000000 0 0 0 B 0 36 0 0 0 0 0 12313 2 0 0 0 0 0 0 0 0 0 0 0 0 36 0 624 0 0 0 0 x_alloc_elemental x_alloc_elemental 
F 31023 2 31024 31025
S 31024 1 3 0 0 30 1 31023 5041 2004 42000 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 what
S 31025 7 3 0 0 13254 1 31023 2375 a0002004 10002000 A 0 0 0 0 B 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 dim
S 31027 6 1 0 0 7 1 31023 170658 40800006 2000 A 0 0 0 0 B 0 38 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_5_2
S 31028 6 1 0 0 7 1 31023 170666 40800006 2000 A 0 0 0 0 B 0 38 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_6_2
S 31029 6 1 0 0 7 1 31023 170674 40800006 2000 A 0 0 0 0 B 0 38 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_b_7_2
S 31030 6 1 0 0 7 1 31023 170682 40800006 2000 A 0 0 0 0 B 0 38 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 z_e_19077
A 13 1 0 0 0 7 629 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 14 1 0 0 0 7 630 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 15 1 0 0 0 7 631 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 18 1 0 0 0 7 633 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 20 2 0 0 0 6 642 0 0 0 20 0 0 0 0 0 0 0 0 0 0 0
A 26 2 0 0 0 6 644 0 0 0 26 0 0 0 0 0 0 0 0 0 0 0
A 37 2 0 0 0 6 645 0 0 0 37 0 0 0 0 0 0 0 0 0 0 0
A 39 2 0 0 0 6 650 0 0 0 39 0 0 0 0 0 0 0 0 0 0 0
A 61 2 0 0 0 7 651 0 0 0 61 0 0 0 0 0 0 0 0 0 0 0
A 62 2 0 0 0 7 652 0 0 0 62 0 0 0 0 0 0 0 0 0 0 0
A 68 1 0 1 0 61 674 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 74 1 0 1 0 67 676 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 78 1 0 3 0 73 678 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 3591 1 0 0 1331 1738 6705 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 3594 1 0 0 1443 1747 6707 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 5255 2 0 0 3061 7 14502 0 0 0 5255 0 0 0 0 0 0 0 0 0 0 0
A 5258 2 0 0 3067 7 14506 0 0 0 5258 0 0 0 0 0 0 0 0 0 0 0
A 5267 2 0 0 3070 7 14507 0 0 0 5267 0 0 0 0 0 0 0 0 0 0 0
A 5494 2 0 0 4671 22 14503 0 0 0 5494 0 0 0 0 0 0 0 0 0 0 0
A 19073 1 0 0 14798 7 31027 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 19074 1 0 0 12740 7 31028 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 19075 1 0 0 15651 7 31029 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
A 19078 1 0 0 17588 7 31030 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
Z
J 69 1 1
V 68 61 7 0
R 0 64 0 0
A 0 6 0 0 1 3 1
A 0 6 0 0 1 37 1
A 0 6 0 0 1 39 1
A 0 6 0 0 1 20 0
J 71 1 1
V 74 67 7 0
R 0 70 0 0
A 0 6 0 0 1 3 1
A 0 6 0 0 1 37 1
A 0 6 0 0 1 39 1
A 0 6 0 0 1 20 0
J 73 1 1
V 78 73 7 0
R 0 76 0 0
A 0 6 0 0 1 39 1
A 0 6 0 0 1 20 0
J 133 1 1
V 3591 1738 7 0
S 0 1738 0 0 0
A 0 6 0 0 1 2 0
J 134 1 1
V 3594 1747 7 0
S 0 1747 0 0 0
A 0 6 0 0 1 2 0
T 14559 4583 0 3 0 0
A 14560 6 0 0 1 3 1
R 14561 4589 0 1
A 0 6 0 5255 1 3 0
R 14562 4594 0 1
A 0 22 0 5255 1 5494 0
A 14563 22 0 0 1 5494 1
A 14564 22 0 0 1 5494 1
A 14565 22 0 0 1 5494 1
A 14566 22 0 0 1 5494 1
A 14567 6 0 0 1 26 1
A 14568 6 0 0 1 26 0
T 14587 4623 0 0 0 0
A 14591 7 4665 0 1 2 1
A 14590 7 0 5258 1 10 1
A 14598 7 4667 0 1 2 1
A 14597 7 0 5267 1 10 1
A 14604 7 4669 0 1 2 1
A 14603 7 0 5258 1 10 1
A 14610 7 4671 0 1 2 1
A 14609 7 0 5258 1 10 1
A 14616 7 4673 0 1 2 1
A 14615 7 0 5258 1 10 1
A 14622 7 4675 0 1 2 1
A 14621 7 0 5258 1 10 0
T 14627 4680 0 3 0 0
T 14630 4623 0 3 0 0
A 14591 7 4665 0 1 2 1
A 14590 7 0 5258 1 10 1
A 14598 7 4667 0 1 2 1
A 14597 7 0 5267 1 10 1
A 14604 7 4669 0 1 2 1
A 14603 7 0 5258 1 10 1
A 14610 7 4671 0 1 2 1
A 14609 7 0 5258 1 10 1
A 14616 7 4673 0 1 2 1
A 14615 7 0 5258 1 10 1
A 14622 7 4675 0 1 2 1
A 14621 7 0 5258 1 10 0
T 14647 4698 0 3 0 0
T 14650 4623 0 3 0 1
A 14591 7 4665 0 1 2 1
A 14590 7 0 5258 1 10 1
A 14598 7 4667 0 1 2 1
A 14597 7 0 5267 1 10 1
A 14604 7 4669 0 1 2 1
A 14603 7 0 5258 1 10 1
A 14610 7 4671 0 1 2 1
A 14609 7 0 5258 1 10 1
A 14616 7 4673 0 1 2 1
A 14615 7 0 5258 1 10 1
A 14622 7 4675 0 1 2 1
A 14621 7 0 5258 1 10 0
T 14651 4623 0 3 0 0
A 14591 7 4665 0 1 2 1
A 14590 7 0 5258 1 10 1
A 14598 7 4667 0 1 2 1
A 14597 7 0 5267 1 10 1
A 14604 7 4669 0 1 2 1
A 14603 7 0 5258 1 10 1
A 14610 7 4671 0 1 2 1
A 14609 7 0 5258 1 10 1
A 14616 7 4673 0 1 2 1
A 14615 7 0 5258 1 10 1
A 14622 7 4675 0 1 2 1
A 14621 7 0 5258 1 10 0
T 14670 4719 0 0 0 0
A 14674 7 4737 0 1 2 1
A 14673 7 0 5258 1 10 1
A 14680 7 4739 0 1 2 1
A 14679 7 0 5258 1 10 0
T 30703 12994 0 3 0 0
A 30704 6 0 0 1 2 0
Z
