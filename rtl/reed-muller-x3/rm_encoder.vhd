--! @author   Salvatore Barone <salvator.barone@studenti.unina.it>
--!           Alfonso Di Martino <alf.dimartino@studenti.unina.it>
--!           Pietro Liguori <pi.liguori@studenti.unina.it>
--! @date     13-04-2017
--! @file     RMEncoder.vhd - Codificador Reed-Muller RM(1, m)
--! @copyright
--! GNU General Public License v3.0 or later (see LICENSE in repository root).
--
-- Copyright (C) 2026 Camilo Home Buriticá (modificaciones)
-- Originated from: https://github.com/piliguori/Reed-Muller-Decoder
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- Changelog:
-- 13-04-2017: Creazione del file e prima implementazione.
-- 02-05-2017: Semplificazione generale del codice (rimozione dipendenze).
-- 06-11-2026: Agregado generic "rep" para multiplicidad (HQC-128: m=7, rep=3, n2=384,
--             generator_matrix_01 => false). rep=1 restaura el comportamiento original.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity rm_encoder is
	Generic (	m 					: 		natural := 7;
				rep					:		natural := 3;
				generator_matrix_01 : 		boolean := true);
    Port (		data_in 			: in 	std_logic_vector (m downto 0);
           		data_out 			: out 	std_logic_vector (rep*2**m-1 downto 0));
end rm_encoder;

architecture Structural of rm_encoder is

	-- tipi matrice usati nel seguito
	type std_logic_matrix1 is array (natural range <>) of std_logic_vector(2**m-1 downto 0);
	type std_logic_matrix2 is array (natural range <>) of std_logic_vector(2**(m-1)-1 downto 0);

	-- matrice di generazione dei codici di Reed-Muller
	signal generation_matrix : std_logic_matrix1(0 to m);

	-- segnale tutti zero, costituisce l'ingresso "data_in0" dei mux usati per il calcolo di am
	constant zero :  std_logic_vector(2**m-1 downto 0) := (others => '0');

	-- matrice le cui righe da 0 a m costituiscono, in ordine
	-- riga i : data_in(i) and generation_matrix(m-i)
	signal am_matrix : std_logic_matrix1(0 to m);

	-- matrice le cui righe sono costituite dalle xor delle righe della matrice am_matrix
	signal am_xored_matrix : std_logic_matrix1(0 to m-1);

	-- parola RM(1,m) singola, prima della ripetizione
	signal codeword : std_logic_vector(2**m-1 downto 0);

begin

	-- generazione della matrice di...generazione
	-- Nota: Vivado non consente l'uso del costrutto
	-- label : if condition generate
	-- ...
	-- else generate
	-- ...
	-- end generate;
	generator_matrix_choice_01 : if generator_matrix_01 = true generate
		generator_matrix_generation : for i in 0 to 2**m-1 generate
			signal_assignment : for j in 0 to m generate
				generation_matrix(j)(2**m-i-1) <=  std_logic(to_unsigned(i+2**m, m+1)(m-j));
			end generate;
		end generate;
	end generate;
	generator_matrix_choice_10 : if generator_matrix_01 = false generate
		generator_matrix_generation : for i in 0 to 2**m-1 generate
			signal_assignment : for j in 0 to m generate
				generation_matrix(j)(i) <=  std_logic(to_unsigned(i+2**m, m+1)(m-j));
			end generate;
		end generate;
	end generate;

	-- riga i : data_in(i) and generation_matrix(m-i)
	am_matrix_generation : for i in 0 to m generate
		with data_in(i) select
			am_matrix(i) <= generation_matrix(m-i) when '1',
							zero when others;
	end generate;

	am_xored_matrix(0) <= am_matrix(0) xor am_matrix(1);
	codeword <= am_xored_matrix(m-1);

	-- molteplicita': la stessa parola viene replicata rep volte
	repetition : for c in 0 to rep-1 generate
		data_out((c+1)*2**m-1 downto c*2**m) <= codeword;
	end generate;
	xor_matrix : for i in 1 to m-1 generate
		am_xored_matrix(i) <= am_xored_matrix(i-1) xor am_matrix(i+1);
	end generate;

end Structural;